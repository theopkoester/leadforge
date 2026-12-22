import SwiftUI
#if os(macOS)
import AppKit
#endif

@main
struct LeadForgeApp: App {
    @State private var viewModel = LeadForgeApp.makeLaunchViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .task {
                    applyLaunchDestinationIfNeeded()
                    await viewModel.loadOnLaunch()
                    applyLaunchDestinationIfNeeded()
                    await applyLaunchDialerActionsIfNeeded()
                    await applyLaunchFindLeadsSubmitIfNeeded()
                    writeLaunchDialerStateIfNeeded()
                    writeLaunchFindLeadsStateIfNeeded()
                    await captureLaunchScreenshotIfNeeded()
                }
        }
        #if os(macOS)
        .windowStyle(.automatic)
        .defaultSize(width: 1440, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandMenu("Go") {
                Button("Lead Inbox") { viewModel.destination = .inbox }
                    .keyboardShortcut("1", modifiers: .command)
                Button("Power Dialer") { viewModel.destination = .powerDialer }
                    .keyboardShortcut("2", modifiers: .command)
                Button("Find Leads") { viewModel.destination = .findLeads }
                    .keyboardShortcut("3", modifiers: .command)
                Button("Search History") { viewModel.destination = .searchHistory }
                    .keyboardShortcut("4", modifiers: .command)
            }

            CommandMenu("Search") {
                Button("Run Search") {
                    viewModel.destination = .findLeads
                    Task { await viewModel.runSearch() }
                }
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(viewModel.destination == .powerDialer)

                Button("Refresh Leads") {
                    Task { await viewModel.refreshLeads() }
                }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(viewModel.isSearching || viewModel.isLoading)
            }
        }
        #endif
    }

    private func applyLaunchDestinationIfNeeded() {
        #if DEBUG
        let raw = ProcessInfo.processInfo.environment["LEADFORGE_START_DESTINATION"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDestination" }).dropFirst().first
        guard let raw, let destination = CRMDestination(rawValue: raw) else { return }
        viewModel.destination = destination
        if destination == .powerDialer {
            applyLaunchDialerFiltersIfNeeded()
            viewModel.startDialerSessionIfNeeded()
        }
        #endif
    }

    private static func makeLaunchViewModel() -> AppViewModel {
        #if DEBUG
        let mock = ProcessInfo.processInfo.environment["LEADFORGE_USE_MOCK"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeUseMock" }).dropFirst().first
        if mock == "1" {
            return AppViewModel.preview()
        }
        #endif
        return AppViewModel()
    }

    private func applyLaunchDialerActionsIfNeeded() async {
        #if DEBUG
        let nextWithoutOutcome = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_NEXT_EMPTY"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerNextEmpty" }).dropFirst().first
        if nextWithoutOutcome == "1" {
            viewModel.requestDialerAdvance()
            return
        }
        let nextWithOutcome = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_NEXT_OUTCOME"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerNextOutcome" }).dropFirst().first
        if nextWithOutcome == "1" {
            viewModel.selectDialerOutcome(.noAnswer)
            viewModel.requestDialerAdvance()
            try? await Task.sleep(for: .milliseconds(800))
            return
        }
        let recordAttempt = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_RECORD_ATTEMPT"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerRecordAttempt" }).dropFirst().first
        if recordAttempt == "1" {
            viewModel.recordDialerCallAttempt()
        }
        let saveNext = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_SAVE_NEXT"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerSaveNext" }).dropFirst().first
        if saveNext == "1" {
            viewModel.selectDialerOutcome(.noAnswer)
            viewModel.saveAndAdvanceDialer()
            if let immediatePath = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_IMMEDIATE_STATE_PATH"], !immediatePath.isEmpty {
                writeDialerState(to: immediatePath)
            }
            if ProcessInfo.processInfo.environment["LEADFORGE_MOCK_SAVE_FAIL"] == "1"
                || ProcessInfo.processInfo.environment["LEADFORGE_MOCK_SAVE_DELAY_MS"] != nil {
                try? await Task.sleep(for: .milliseconds(600))
            }
        }
        let openCompleted = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_OPEN_COMPLETED"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerOpenCompleted" }).dropFirst().first
        if openCompleted == "1", let completedID = viewModel.dialerSession?.completedIDs.first {
            viewModel.selectDialerLead(completedID)
        }
        let returnCurrent = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_RETURN_CURRENT"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerReturnCurrent" }).dropFirst().first
        if returnCurrent == "1", let activeID = viewModel.dialerSession?.activeLeadID {
            viewModel.selectDialerLead(activeID)
        }
        let multiWebsite = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_MULTI_WEBSITE"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerMultiWebsite" }).dropFirst().first
        if multiWebsite == "1" {
            var filters = viewModel.dialerFilters
            filters.websiteTypes = [.missing, .socialOnly]
            viewModel.setFilters(filters, for: .dialer)
        }
        let showFilters = ProcessInfo.processInfo.environment["LEADFORGE_SHOW_DIALER_FILTERS"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeShowDialerFilters" }).dropFirst().first
        if showFilters == "1" {
            viewModel.debugPresentDialerFilters = true
            try? await Task.sleep(for: .milliseconds(400))
        }
        let unverifiedDialer = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_WEBSITE_UNVERIFIED"]
        if unverifiedDialer == "1" {
            var filters = viewModel.dialerFilters
            filters.websiteTypes = [.unverified]
            viewModel.setFilters(filters, for: .dialer)
        }
        let unverifiedInbox = ProcessInfo.processInfo.environment["LEADFORGE_INBOX_WEBSITE_UNVERIFIED"]
        if unverifiedInbox == "1" {
            var filters = viewModel.filters
            filters.websiteTypes = [.unverified]
            viewModel.setFilters(filters, for: .inbox)
        }
        let selectUnverified = ProcessInfo.processInfo.environment["LEADFORGE_SELECT_UNVERIFIED"]
        if selectUnverified == "1",
           let leadID = viewModel.store.leads.first(where: { $0.websiteType == .unverified })?.id {
            viewModel.selectDialerLead(leadID)
        }
        #endif
    }

    private func writeLaunchDialerStateIfNeeded() {
        #if DEBUG
        guard let path = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_STATE_PATH"], !path.isEmpty else { return }
        writeDialerState(to: path)
        #endif
    }

    private func writeDialerState(to path: String) {
        #if DEBUG
        let session = viewModel.dialerSession
        let currentName = session?.currentLeadID.flatMap { viewModel.dialerLead(for: $0)?.name } ?? ""
        let completedNames = (session?.completedIDs ?? []).compactMap { viewModel.dialerLead(for: $0)?.name }
        let activeName = session?.activeLeadID.flatMap { viewModel.dialerLead(for: $0)?.name } ?? ""
        let viewingCompleted = session?.isViewingCompletedLead ?? false
        let remainingNames = (session?.leadIDs ?? []).compactMap { id -> String? in
            guard let session, id != session.activeLeadID, !session.completedIDs.contains(id) else { return nil }
            return viewModel.dialerLead(for: id)?.name
        }
        let dialerQueueNames = viewModel.dialerQueueLeads.map(\.name)
        let dialerWebsiteTypes = viewModel.dialerFilters.websiteTypes.map(\.displayLabel).sorted()
        let inboxWebsiteTypes = viewModel.filters.websiteTypes.map(\.displayLabel).sorted()
        let unverifiedLead = viewModel.store.leads.first { $0.websiteType == .unverified }
        let payload: [String: Any] = [
            "parsedUnverifiedLabel": WebsiteType.parse("unverified")?.displayLabel ?? "",
            "unknownTypeMapsToMissing": WebsiteType.parse("not-a-real-type") == nil,
            "unverifiedLeadName": unverifiedLead?.name ?? "",
            "unverifiedChip": unverifiedLead?.websiteType.displayLabel ?? "",
            "unverifiedSummary": unverifiedLead.map { LeadFormatting.compactAuditSummary($0) } ?? "",
            "unverifiedAudit": unverifiedLead.map { LeadFormatting.auditSummary($0) } ?? "",
            "unverifiedFilterLabels": WebsiteType.allCases.map(\.displayLabel),
            "inboxFilteredNames": viewModel.filteredLeads.map(\.name),
            "currentName": currentName,
            "activeName": activeName,
            "completedNames": completedNames,
            "remainingNames": remainingNames,
            "dialerQueueNames": dialerQueueNames,
            "dialerWebsiteTypes": dialerWebsiteTypes,
            "inboxWebsiteTypes": inboxWebsiteTypes,
            "inboxLeadCount": viewModel.filteredLeads.count,
            "queueSectionOrder": ["Current", "Remaining", "Completed"],
            "selectedOutcome": session?.selectedOutcome?.rawValue ?? "",
            "viewingCompleted": viewingCompleted,
            "callAvailable": !viewingCompleted && !(session?.currentLeadID.flatMap { viewModel.dialerLead(for: $0)?.phone } ?? "").isEmpty,
            "currentSaved": session?.currentSaved ?? false,
            "lastError": viewModel.lastError ?? "",
            "remainingCount": session?.remainingCount ?? 0,
            "attempted": session?.attempted ?? 0,
            "reached": session?.reached ?? 0,
            "interested": session?.interested ?? 0,
            "statsDay": DialerDailyStatsStore.todayKey(),
            "mock": !viewModel.usesAPI
        ]
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
        #endif
    }

    private func applyLaunchDialerFiltersIfNeeded() {
        #if DEBUG
        let raw = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_FILTERS"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerFilters" }).dropFirst().first
        guard raw == "1" else { return }
        var filters = LeadFilters()
        filters.contacted = false
        filters.websiteType = .missing
        viewModel.setFilters(filters, for: .dialer)
        #endif
    }

    private func captureLaunchScreenshotIfNeeded() async {
        #if DEBUG
        guard let path = ProcessInfo.processInfo.environment["LEADFORGE_SCREENSHOT_PATH"], !path.isEmpty else { return }
        let showingFilters = ProcessInfo.processInfo.environment["LEADFORGE_SHOW_DIALER_FILTERS"] == "1"
        try? await Task.sleep(for: .seconds(showingFilters ? 4.2 : 3.0))
        #if os(macOS)
        let visibleWindows = NSApp.windows.filter(\.isVisible)
        if showingFilters, let dumpPath = ProcessInfo.processInfo.environment["LEADFORGE_WINDOW_DUMP_PATH"], !dumpPath.isEmpty {
            let lines = visibleWindows.map { window in
                "title=\(window.title) sheet=\(window.isSheet) key=\(window.isKeyWindow) main=\(window.isMainWindow) size=\(Int(window.frame.width))x\(Int(window.frame.height))"
            }
            try? lines.joined(separator: "\n").write(to: URL(fileURLWithPath: dumpPath), atomically: true, encoding: .utf8)
        }
        let window: NSWindow?
        if showingFilters {
            window = visibleWindows.first(where: { $0.title.localizedCaseInsensitiveContains("Filters") })
                ?? visibleWindows.first(where: { $0.isSheet })
                ?? NSApp.keyWindow
                ?? visibleWindows.first
        } else {
            window = visibleWindows.first(where: { $0.isMainWindow }) ?? visibleWindows.first ?? NSApp.keyWindow
        }
        guard let window, let view = window.contentView else { return }
        let bounds = view.bounds
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        view.cacheDisplay(in: bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
        try? await Task.sleep(for: .milliseconds(300))
        NSApp.terminate(nil)
        #endif
        #endif
    }

    private func applyLaunchFindLeadsSubmitIfNeeded() async {
        #if DEBUG
        let emptySubmit = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_EMPTY"]
        let filledSubmit = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_SUBMIT"]
        let queuedSubmit = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_QUEUE"]
        guard emptySubmit == "1" || filledSubmit == "1" || queuedSubmit == "1" else { return }
        viewModel.destination = .findLeads
        if emptySubmit == "1" {
            viewModel.searchForm.keyword = ""
            viewModel.searchForm.city = ""
            viewModel.searchForm.state = ""
            await viewModel.runSearch()
            return
        }
        viewModel.searchForm.keyword = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_KEYWORD"] ?? "plumbing"
        viewModel.searchForm.city = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_CITY"] ?? "Tampa"
        viewModel.searchForm.state = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_STATE"] ?? "FL"
        if queuedSubmit == "1" {
            let first = Task { await viewModel.runSearch() }
            try? await Task.sleep(for: .milliseconds(80))
            viewModel.searchForm.keyword = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_QUEUE_KEYWORD"] ?? "electrical"
            viewModel.searchForm.city = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_QUEUE_CITY"] ?? "Orlando"
            viewModel.searchForm.state = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_QUEUE_STATE"] ?? "FL"
            await viewModel.runSearch()
            await first.value
            return
        }
        await viewModel.runSearch()
        #endif
    }

    private func writeLaunchFindLeadsStateIfNeeded() {
        #if DEBUG
        guard let path = ProcessInfo.processInfo.environment["LEADFORGE_FIND_LEADS_STATE_PATH"], !path.isEmpty else { return }
        let latest = viewModel.searchHistory.first
        let payload: [String: Any] = [
            "keyword": viewModel.searchForm.keyword,
            "city": viewModel.searchForm.city,
            "state": viewModel.searchForm.state,
            "showSearchValidationAlert": viewModel.showSearchValidationAlert,
            "isSearching": viewModel.isSearching,
            "lastSearchSummary": viewModel.lastSearchSummary ?? "",
            "lastError": viewModel.lastError ?? "",
            "historyCount": viewModel.searchHistory.count,
            "latestKeyword": latest?.keyword ?? "",
            "latestCity": latest?.city ?? "",
            "latestState": latest?.state ?? "",
            "latestResultCount": latest?.resultCount ?? 0,
            "historyKeywords": viewModel.searchHistory.map(\.keyword),
            "historyCities": viewModel.searchHistory.map(\.city),
            "queuedSearchCount": viewModel.queuedSearchCount,
            "maxConcurrentSearches": viewModel.debugMaxConcurrentSearches,
            "mock": !viewModel.usesAPI
        ]
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
        #endif
    }
}
