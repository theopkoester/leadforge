import Foundation
import Observation

@Observable
@MainActor
final class AppViewModel {
    private enum StoreBacking {
        case api(APILeadStore)
        case mock(MockLeadStore)
    }

    private var backing: StoreBacking

    var isLoading = false
    var lastError: String?
    var showSearchValidationAlert = false
    var destination: CRMDestination = .inbox
    var selectedLeadIDs: Set<String> = []
    var lastSearchSummary: String?
    var dialerSession: DialerSession?
    var isSavingOutreach = false
    var callQueueSettings = CallQueueSettings.load()
    var selectedQueueCategory: CallQueueCategory = .readyToCall
    var pendingFollowUp: PendingOutcomeFollowUp?
    var earlyCallOverrideIDs: Set<String> = []
    var serverQueueLeads: [CallQueueCategory: [Business]] = [:]
    var callQueueAPIAvailable = false
    var dialerFilters = LeadFilters()
    var dialerSortOption: LeadSortOption = .recommended
    var dialerEligibilityScope: DialerEligibilityScope = .allEligible
    var dialerPoolIDs: Set<String>?
    var dialerFilterHoldMessage: String?
    var debugPresentDialerFilters = false
    var queuedSearchCount = 0
    private var outcomeAttemptIDs: [String: String] = [:]
    private var searchRunnerActive = false
    private var queuedSearches: [QueuedLeadSearch] = []

    init(store: APILeadStore = APILeadStore()) {
        backing = .api(store)
    }

    init(mockStore: MockLeadStore) {
        backing = .mock(mockStore)
        mockStore.ensureSelection()
    }

    var usesAPI: Bool {
        if case .api = backing { return true }
        return false
    }

    var usesCallQueueAPI: Bool {
        callQueueAPIAvailable && store.usesCallQueueAPI
    }

    var store: any LeadStore {
        switch backing {
        case .api(let store): return store
        case .mock(let store): return store
        }
    }

    var filteredLeads: [Business] { store.filteredLeads }
    var archivedLeads: [Business] { store.archivedLeads }
    var selectedLead: Business? { store.selectedLead }
    var searchHistory: [SearchHistoryEntry] { store.searchHistory }

    var inboxCount: Int { store.leads.filter { !$0.archived }.count }
    var archivedCount: Int { archivedLeads.count }
    var callQueueLeads: [Business] {
        if usesCallQueueAPI, let server = serverQueueLeads[.readyToCall] {
            return server
        }
        return CallEligibilityService.readyToCallLeads(
            from: store.leads,
            settings: callQueueSettings,
            earlyOverrideIDs: earlyCallOverrideIDs
        )
    }

    var dialerQueueLeads: [Business] {
        let completed = Set(dialerSession?.completedIDs ?? [])
        let eligible = callQueueLeads.filter { lead in
            guard !completed.contains(lead.id) else { return false }
            if let pool = dialerPoolIDs, !pool.contains(lead.id) { return false }
            return matchesDialerEligibilityScope(lead)
        }
        let filtered = LeadFiltering.apply(eligible, filters: dialerFilters)
        return LeadSorting.sorted(filtered, by: dialerSortOption)
    }

    func leads(in category: CallQueueCategory) -> [Business] {
        if usesCallQueueAPI, let server = serverQueueLeads[category] {
            return server
        }
        return CallEligibilityService.leads(in: category, from: store.leads, settings: callQueueSettings)
    }

    func eligibility(for lead: Business) -> CallEligibility {
        CallEligibilityService.snapshot(
            for: lead,
            settings: callQueueSettings,
            earlyCallOverride: earlyCallOverrideIDs.contains(lead.id)
        )
    }

    func saveCallQueueSettings() {
        callQueueSettings.save()
        if dialerSession != nil {
            refreshDialerQueuePreservingSession()
        }
        guard usesCallQueueAPI else { return }
        Task {
            do {
                try await store.saveServerCallSettings(callQueueSettings)
                try await refreshCallQueues()
            } catch {
                lastError = "Calling intervals were kept on this device, but the API did not persist them: \(formatError(error))"
            }
        }
    }
    var todayLeads: [Business] {
        let calendar = Calendar.current
        return store.leads.filter { lead in
            guard !lead.archived else { return false }
            if let followUpDate = lead.followUpDate, followUpDate <= calendar.startOfDay(for: Date()).addingTimeInterval(24 * 60 * 60 - 1) {
                return true
            }
            return lead.priorityScore == .high && !lead.contacted
        }
        .sorted { lhs, rhs in
            (lhs.followUpDate ?? .distantFuture) < (rhs.followUpDate ?? .distantFuture)
        }
    }
    var pendingSearch: PendingSearchEntry? { store.pendingSearch }
    var isSearching: Bool { store.isSearching || searchRunnerActive }

    var selectedLeadID: String? {
        get { store.selectedLeadID }
        set { store.selectedLeadID = newValue }
    }

    var filters: LeadFilters {
        get { store.filters }
        set { store.filters = newValue; store.ensureSelection() }
    }

    var sortOption: LeadSortOption {
        get { store.sortOption }
        set { store.sortOption = newValue; store.ensureSelection() }
    }

    func filters(for scope: LeadFilterScope) -> LeadFilters {
        scope == .dialer ? dialerFilters : filters
    }

    func setFilters(_ filters: LeadFilters, for scope: LeadFilterScope) {
        switch scope {
        case .inbox:
            self.filters = filters
        case .dialer:
            dialerFilters = filters
            refreshDialerQueuePreservingSession()
        }
    }

    func sortOption(for scope: LeadFilterScope) -> LeadSortOption {
        scope == .dialer ? dialerSortOption : sortOption
    }

    func setSortOption(_ option: LeadSortOption, for scope: LeadFilterScope) {
        switch scope {
        case .inbox:
            sortOption = option
        case .dialer:
            dialerSortOption = option
            refreshDialerQueuePreservingSession()
        }
    }

    func clearFilters(for scope: LeadFilterScope) {
        switch scope {
        case .inbox:
            clearFilters()
        case .dialer:
            dialerFilters = LeadFilters()
            dialerEligibilityScope = .allEligible
            refreshDialerQueuePreservingSession()
        }
    }

    func setDialerEligibilityScope(_ scope: DialerEligibilityScope) {
        dialerEligibilityScope = scope
        refreshDialerQueuePreservingSession()
    }

    var searchForm: SearchFormState {
        get { store.searchForm }
        set { store.searchForm = newValue }
    }

    var placesUsage: PlacesUsage? { store.placesUsage }

    var statusMessage: String {
        if let lastError, !lastError.isEmpty {
            return "Error: \(lastError)"
        }
        if isLoading {
            return "Loading leads from LeadFinder API..."
        }
        if store.isSearching, let pending = store.pendingSearch {
            let location = [pending.city, pending.state].filter { !$0.isEmpty }.joined(separator: ", ")
            return "Searching \(pending.keyword) in \(location.isEmpty ? "Unknown location" : location)..."
        }
        if usesAPI {
            let count = store.filteredLeads.count
            return "LeadFinder API · \(count) lead\(count == 1 ? "" : "s") loaded"
        }
        let mode = store.searchForm.useSampleData ? "Sample data mode" : "Mock data mode"
        let count = store.filteredLeads.count
        return "\(mode) · \(count) lead\(count == 1 ? "" : "s") loaded"
    }

    func loadOnLaunch() async {
        guard usesAPI else {
            store.ensureSelection()
            return
        }
        isLoading = true
        lastError = nil
        defer { isLoading = false }

        do {
            try await store.refreshLeads()
            store.ensureSelection()
        } catch {
            lastError = formatError(error)
            return
        }

        await store.probeCallQueueAPI()
        callQueueAPIAvailable = store.usesCallQueueAPI
        if usesCallQueueAPI {
            await loadServerCallSettings()
            try? await refreshCallQueues()
        }

        do {
            try await store.loadSearchHistory()
        } catch {
            // Search history is non-fatal; leads are already loaded.
            lastError = formatError(error)
        }

        do {
            try await store.refreshArchivedLeads()
        } catch {
            // Archived leads are non-fatal on launch.
        }

        await store.refreshPlacesUsage()
    }

    func runSearch() async {
        let keyword = searchForm.keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = searchForm.city.trimmingCharacters(in: .whitespacesAndNewlines)
        let state = searchForm.state.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty, !city.isEmpty, !state.isEmpty else {
            showSearchValidationAlert = true
            return
        }
        let request = QueuedLeadSearch(keyword: keyword, city: city, state: state)
        searchForm.keyword = ""
        if searchRunnerActive {
            queuedSearches.append(request)
            queuedSearchCount = queuedSearches.count
            return
        }
        searchRunnerActive = true
        defer {
            searchRunnerActive = false
            queuedSearchCount = queuedSearches.count
        }
        await executeSearch(request)
        while !queuedSearches.isEmpty {
            let next = queuedSearches.removeFirst()
            queuedSearchCount = queuedSearches.count
            await executeSearch(next)
        }
    }

    private func executeSearch(_ request: QueuedLeadSearch) async {
        let visible = searchForm
        searchForm.keyword = request.keyword
        searchForm.city = request.city
        searchForm.state = request.state
        lastError = nil
        lastSearchSummary = nil
        do {
            try await store.runSearch()
            let latest = store.searchHistory.first
            if let latest {
                lastSearchSummary = "\(latest.resultCount) result\(latest.resultCount == 1 ? "" : "s") for \(latest.keyword) in \(latest.locationLabel)."
            } else {
                lastSearchSummary = "Search completed."
            }
        } catch {
            lastError = formatError(error)
        }
        searchForm.keyword = visible.keyword
        searchForm.city = visible.city
        searchForm.state = visible.state
    }

    var debugMaxConcurrentSearches: Int {
        if case .mock(let store) = backing {
            return store.maxConcurrentSearches
        }
        return 0
    }

    func refreshLeads() async {
        lastError = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await store.refreshLeads()
            try? await store.refreshArchivedLeads()
            store.ensureSelection()
            await store.refreshPlacesUsage()
            await store.probeCallQueueAPI()
            callQueueAPIAvailable = store.usesCallQueueAPI
            if usesCallQueueAPI {
                try? await refreshCallQueues()
            } else {
                serverQueueLeads = [:]
            }
        } catch {
            lastError = formatError(error)
        }
    }

    func clearFilters() {
        store.clearFilters()
    }

    func applyHistory(_ entry: SearchHistoryEntry) {
        store.applyHistory(entry)
        destination = .findLeads
    }

    func selectLead(_ leadID: String?) {
        selectedLeadID = leadID
    }

    func leads(for status: OutreachStatus) -> [Business] {
        store.leads.filter { !$0.archived && $0.outreachStatus == status }
    }

    var inboxCategories: [String] {
        Array(Set(store.leads.compactMap { lead in
            let keyword = lead.searchKeyword?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return (!lead.archived && !keyword.isEmpty) ? keyword : nil
        })).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func applyNewLeadsView(for scope: LeadFilterScope = .inbox) {
        clearFilters(for: scope)
        var updated = filters(for: scope)
        updated.contacted = false
        setFilters(updated, for: scope)
    }

    func applyHotLeadsView(for scope: LeadFilterScope = .inbox) {
        clearFilters(for: scope)
        var updated = filters(for: scope)
        updated.priorityScore = .high
        updated.contacted = false
        setFilters(updated, for: scope)
    }

    func applyFollowUpView(for scope: LeadFilterScope = .inbox) {
        clearFilters(for: scope)
        var updated = filters(for: scope)
        updated.contacted = true
        setFilters(updated, for: scope)
    }

    func updatePriority(_ priority: Priority, for leadID: String) {
        store.updatePriority(leadID: leadID, priority: priority)
    }

    func updateNotes(_ notes: String, for leadID: String) {
        let lead = store.leads.first { $0.id == leadID } ?? store.archivedLeads.first { $0.id == leadID }
        let persisted = lead?.notesBySavingConversation(notes) ?? notes
        let current = lead?.storedNoteItems().joined(separator: "; ") ?? ""
        guard persisted != current else { return }
        store.updateNotes(leadID: leadID, notes: persisted)
    }

    func updateOutreachState(for leadID: String, status: OutreachStatus, nextAction: NextAction?, followUpDate: Date?) {
        Task {
            do {
                try await store.updateOutreachState(
                    leadID: leadID,
                    status: status,
                    nextAction: nextAction,
                    followUpDate: followUpDate
                )
            } catch {
                lastError = formatError(error)
            }
        }
    }

    func logOutreachAction(
        for leadID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date = Date()
    ) {
        Task {
            do {
                try await persistOutreachAction(
                    for: leadID,
                    actionType: actionType,
                    notes: notes,
                    occurredAt: occurredAt
                )
            } catch {
                lastError = formatError(error)
            }
        }
    }

    func persistOutreachAction(
        for leadID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date = Date()
    ) async throws {
        isSavingOutreach = true
        defer { isSavingOutreach = false }
        try await store.logOutreachAction(
            leadID: leadID,
            actionType: actionType,
            notes: notes,
            occurredAt: occurredAt
        )
    }

    func persistCallOutcome(for leadID: String, outcome: CallOutcome, extraNotes: String) async throws {
        if usesCallQueueAPI, outcome.requiresFollowUpPrompt {
            pendingFollowUp = PendingOutcomeFollowUp(
                leadID: leadID,
                kind: outcome == .interested ? .interestedPreview : .requestedCallback,
                outreachAlreadySaved: false,
                outcomeID: outcomeID(for: leadID, outcome: outcome),
                extraNotes: extraNotes,
                occurredAt: Date()
            )
            return
        }

        if usesCallQueueAPI {
            try await recordServerCallOutcome(
                leadID: leadID,
                outcome: outcome,
                extraNotes: extraNotes,
                email: nil,
                contactName: nil,
                callbackAt: nil
            )
            return
        }

        try await persistOutreachAction(
            for: leadID,
            actionType: outcome.persistedActionType,
            notes: outcome.persistedNotes(extra: extraNotes)
        )
        if let status = outcome.resultingStatus {
            let lead = store.leads.first { $0.id == leadID } ?? store.archivedLeads.first { $0.id == leadID }
            try await store.updateOutreachState(
                leadID: leadID,
                status: status,
                nextAction: outcome == .interested ? .sendWebsiteAudit : lead?.nextAction,
                followUpDate: lead?.followUpDate
            )
        }

        if outcome.requiresFollowUpPrompt {
            pendingFollowUp = PendingOutcomeFollowUp(
                leadID: leadID,
                kind: outcome == .interested ? .interestedPreview : .requestedCallback,
                outreachAlreadySaved: true
            )
        }
    }

    func persistLeadContact(leadID: String, phone: String, email: String, contactName: String) async throws {
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = contactName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard usesCallQueueAPI else {
            throw LeadFinderAPIClient.APIError.validation(
                message: "The current LeadFinder API does not store phone, email, or contact name yet."
            )
        }
        try await store.updateLeadContact(
            leadID: leadID,
            phone: trimmedPhone.isEmpty ? nil : trimmedPhone,
            email: trimmedEmail.isEmpty ? nil : trimmedEmail,
            contactName: trimmedName.isEmpty ? nil : trimmedName
        )
    }

    func persistConfirmedEmail(leadID: String, email: String, contactName: String) async throws {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = contactName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, trimmedEmail.contains("@") else {
            throw DialerError.invalidEmail
        }
        guard let lead = store.leads.first(where: { $0.id == leadID }) else {
            throw DialerError.noActiveLead
        }

        if usesCallQueueAPI {
            try await store.updateLeadContact(
                leadID: leadID,
                phone: nil,
                email: trimmedEmail,
                contactName: trimmedName.isEmpty ? nil : trimmedName
            )
            return
        }

        let emailNote = trimmedName.isEmpty
            ? "Confirmed email: \(trimmedEmail)"
            : "Confirmed email: \(trimmedEmail) (\(trimmedName))"
        if lead.outreachHistory.contains(where: { $0.notes.localizedCaseInsensitiveContains(trimmedEmail) }) {
            return
        }
        try await persistOutreachAction(
            for: leadID,
            actionType: .other,
            notes: emailNote
        )
    }

    func completeInterestedFollowUp(
        leadID: String,
        email: String,
        contactName: String
    ) async throws {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = contactName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, trimmedEmail.contains("@") else {
            throw DialerError.invalidEmail
        }

        if usesCallQueueAPI, pendingFollowUp?.outreachAlreadySaved != true {
            try await recordServerCallOutcome(
                leadID: leadID,
                outcome: .interested,
                extraNotes: pendingFollowUp?.extraNotes ?? "",
                email: trimmedEmail,
                contactName: trimmedName.isEmpty ? nil : trimmedName,
                callbackAt: nil
            )
            pendingFollowUp?.outreachAlreadySaved = true
            return
        }

        try await persistConfirmedEmail(leadID: leadID, email: trimmedEmail, contactName: trimmedName)
    }

    func completeCallbackFollowUp(leadID: String, dueDate: Date, useCalendar: Bool) async throws {
        guard let lead = store.leads.first(where: { $0.id == leadID })
            ?? store.archivedLeads.first(where: { $0.id == leadID }) else {
            throw DialerError.noActiveLead
        }

        if usesCallQueueAPI, pendingFollowUp?.outreachAlreadySaved != true {
            try await recordServerCallOutcome(
                leadID: leadID,
                outcome: .requestedCallback,
                extraNotes: pendingFollowUp?.extraNotes ?? "",
                email: nil,
                contactName: nil,
                callbackAt: dueDate
            )
            pendingFollowUp?.outreachAlreadySaved = true
        }

        try await scheduleCallback(for: lead, dueDate: dueDate, useCalendar: useCalendar)
    }

    func createPreviewReminder(
        for lead: Business,
        email: String,
        contactName: String,
        dueDate: Date
    ) async throws {
        let title = "Send website preview — \(lead.name)"
        if try await EventSchedulingService.shared.incompleteReminderExists(
            identifier: PreviewReminderStore.reminderID(for: lead.id),
            title: title
        ) {
            return
        }

        let notes = [
            "Company: \(lead.name)",
            contactName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : "Contact: \(contactName)",
            "Confirmed email: \(email)",
            "Phone: \(lead.phone ?? "No phone on file")",
            "Task: Send website preview",
            lead.conversationNotes().isEmpty ? nil : "Conversation notes: \(lead.conversationNotes())",
            "LeadForge: \(LeadDeepLink.url(for: lead.id).absoluteString)"
        ].compactMap { $0 }.joined(separator: "\n")

        let reminderID = try await EventSchedulingService.shared.createReminder(
            title: title,
            notes: notes,
            dueDate: dueDate
        )
        PreviewReminderStore.setReminderID(reminderID, for: lead.id)
    }

    func scheduleCallback(
        for lead: Business,
        dueDate: Date,
        useCalendar: Bool
    ) async throws {
        if useCalendar {
            try await EventSchedulingService.shared.createMeeting(
                title: "Callback: \(lead.name)",
                notes: [
                    LeadFormatting.categoryLocation(lead),
                    lead.phone ?? "",
                    LeadDeepLink.url(for: lead.id).absoluteString
                ].filter { !$0.isEmpty }.joined(separator: "\n"),
                startDate: dueDate
            )
        } else {
            _ = try await EventSchedulingService.shared.createReminder(
                title: "Callback: \(lead.name)",
                notes: [
                    LeadFormatting.categoryLocation(lead),
                    lead.phone ?? "",
                    LeadDeepLink.url(for: lead.id).absoluteString
                ].filter { !$0.isEmpty }.joined(separator: "\n"),
                dueDate: dueDate
            )
        }
        try await store.updateOutreachState(
            leadID: lead.id,
            status: .followUpScheduled,
            nextAction: .followUp,
            followUpDate: dueDate
        )
    }

    func reactivateLead(_ leadID: String) async throws {
        if usesCallQueueAPI {
            try await store.reactivateCallLead(leadID: leadID)
            try await refreshCallQueues()
            return
        }
        try await store.updateOutreachState(
            leadID: leadID,
            status: .contacted,
            nextAction: .callDecisionMaker,
            followUpDate: nil
        )
    }

    func markPhoneCorrected(for leadID: String, phone: String) async throws {
        let trimmed = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw DialerError.invalidPhone
        }

        if usesCallQueueAPI {
            try await store.updateLeadContact(
                leadID: leadID,
                phone: trimmed,
                email: nil,
                contactName: nil
            )
            if store.leads.first(where: { $0.id == leadID })?.phoneValid != true {
                throw DialerError.phoneStillInvalid
            }
            try await refreshCallQueues()
            return
        }

        try await persistOutreachAction(
            for: leadID,
            actionType: .other,
            notes: "Phone corrected"
        )
    }

    func allowEarlyCall(for leadID: String) {
        earlyCallOverrideIDs.insert(leadID)
        if usesCallQueueAPI {
            Task { try? await refreshCallQueues() }
        }
    }

    func refreshCallQueues() async throws {
        guard usesCallQueueAPI else {
            serverQueueLeads = [:]
            return
        }
        var next: [CallQueueCategory: [Business]] = [:]
        for category in CallQueueCategory.allCases {
            let overrideEarly = category == .readyToCall && !earlyCallOverrideIDs.isEmpty
            next[category] = try await store.fetchCallQueue(category: category, overrideEarly: overrideEarly)
        }
        serverQueueLeads = next
        if dialerSession != nil {
            refreshDialerQueuePreservingSession()
        }
    }

    func openLeadDeepLink(_ url: URL) {
        guard let leadID = LeadDeepLink.leadID(from: url) else { return }
        destination = .inbox
        selectLead(leadID)
    }

    func startDialerSessionIfNeeded() {
        syncDialerDailyStatsForCurrentDay()
        if dialerSession == nil || (dialerSession?.leadIDs.isEmpty ?? true) {
            startDialerSession()
        } else if let currentID = dialerSession?.currentLeadID {
            selectLead(currentID)
        }
    }

    func startDialerSession() {
        dialerPoolIDs = nil
        beginDialerSession(with: dialerQueueLeads.map(\.id))
    }

    func startDialerSessionFromInboxResults() {
        dialerFilters = filters
        dialerSortOption = sortOption
        dialerEligibilityScope = .allEligible
        let eligibleIDs = Set(callQueueLeads.map(\.id))
        dialerPoolIDs = Set(filteredLeads.map(\.id).filter { eligibleIDs.contains($0) })
        beginDialerSession(with: dialerQueueLeads.map(\.id))
        destination = .powerDialer
    }

    func addSelectedLeadsToDialerSession() {
        let eligibleIDs = Set(callQueueLeads.map(\.id))
        let selected = selectedLeadIDs.filter { eligibleIDs.contains($0) }
        guard !selected.isEmpty else {
            lastError = "Select eligible leads before adding them to Power Dialer."
            return
        }
        if var session = dialerSession {
            var pool = dialerPoolIDs ?? Set(session.leadIDs)
            pool.formUnion(selected)
            dialerPoolIDs = pool
            refreshDialerQueuePreservingSession()
            destination = .powerDialer
            return
        }
        dialerPoolIDs = Set(selected)
        beginDialerSession(with: dialerQueueLeads.map(\.id))
        destination = .powerDialer
    }

    func toggleInboxLeadSelection(_ leadID: String) {
        if selectedLeadIDs.contains(leadID) {
            selectedLeadIDs.remove(leadID)
        } else {
            selectedLeadIDs.insert(leadID)
        }
        selectedLeadID = leadID
    }

    func discardDialerUnsavedWork() {
        guard var session = dialerSession, let leadID = session.currentLeadID else { return }
        session.selectedOutcome = nil
        session.notes = dialerLead(for: leadID)?.conversationNotes() ?? ""
        session.currentSaved = true
        dialerSession = session
        dialerFilterHoldMessage = nil
        refreshDialerQueuePreservingSession()
    }

    func refreshDialerQueuePreservingSession() {
        syncDialerDailyStatsForCurrentDay()
        guard var session = dialerSession else { return }
        let remaining = dialerQueueLeads.map(\.id)
        let currentID = session.currentLeadID
        let currentMatches = currentID.map { remaining.contains($0) } ?? false
        let currentCompleted = currentID.map { session.completedIDs.contains($0) } ?? false
        let unsaved = hasUnsavedDialerWork(session)

        if let currentID, !currentMatches, !currentCompleted, unsaved {
            var ids = session.completedIDs
            if !ids.contains(currentID) {
                ids.append(currentID)
            }
            ids.append(contentsOf: remaining.filter { $0 != currentID && !session.completedIDs.contains($0) })
            session.leadIDs = ids
            session.currentIndex = ids.firstIndex(of: currentID) ?? 0
            dialerSession = session
            dialerFilterHoldMessage = "This lead no longer matches the current filters. Save or discard before moving on."
            return
        }

        dialerFilterHoldMessage = nil
        var ids = session.completedIDs
        if let currentID, !ids.contains(currentID) {
            ids.append(currentID)
        }
        ids.append(contentsOf: remaining.filter { !ids.contains($0) })
        session.leadIDs = ids
        if let currentID, let index = ids.firstIndex(of: currentID) {
            session.currentIndex = index
        } else if let next = remaining.first, let index = ids.firstIndex(of: next) {
            session.currentIndex = index
            session.selectedOutcome = nil
            session.currentSaved = false
        } else {
            session.currentIndex = min(session.currentIndex, max(ids.count - 1, 0))
        }
        if let active = session.activeLeadID, !ids.contains(active) {
            session.activeLeadID = session.leadIDs.first { !session.completedIDs.contains($0) } ?? session.currentLeadID
        }
        hydrateCompletedDialerOutcomes(&session)
        if session.isViewingCompletedLead {
            applyDialerViewingState(&session)
        }
        dialerSession = session
        if let current = session.currentLeadID {
            selectLead(current)
            loadDialerNotesFromCurrentLead()
        }
        if currentID != session.currentLeadID {
            lastError = nil
        }
        persistDialerDailyStats()
    }

    private func beginDialerSession(with ids: [String]) {
        dialerFilterHoldMessage = nil
        let stats = DialerDailyStatsStore.load()
        var sessionIDs = stats.completedIDs
        sessionIDs.append(contentsOf: ids.filter { !sessionIDs.contains($0) })
        var session = DialerSession.start(leadIDs: sessionIDs)
        session.completedIDs = stats.completedIDs
        session.skippedIDs = stats.skippedIDs
        session.completedOutcomes = stats.completedOutcomes
        session.attempted = stats.attempted
        session.reached = stats.reached
        session.interested = stats.interested
        if let firstOpen = sessionIDs.first(where: { !stats.completedIDs.contains($0) }),
           let index = sessionIDs.firstIndex(of: firstOpen) {
            session.currentIndex = index
            session.activeLeadID = firstOpen
        } else {
            session.activeLeadID = session.currentLeadID
        }
        hydrateCompletedDialerOutcomes(&session)
        applyDialerViewingState(&session)
        dialerSession = session
        if let current = session.currentLeadID {
            selectLead(current)
        }
        loadDialerNotesFromCurrentLead()
        persistDialerDailyStats()
    }

    private func matchesDialerEligibilityScope(_ lead: Business) -> Bool {
        switch dialerEligibilityScope {
        case .allEligible:
            return true
        case .neverContacted:
            return CallEligibilityService.belongs(lead, to: .neverContacted, settings: callQueueSettings)
                || eligibility(for: lead).category == .neverContacted
        case .eligibleRetries:
            return CallEligibilityService.belongs(lead, to: .eligibleForRetry, settings: callQueueSettings)
                || eligibility(for: lead).category == .eligibleForRetry
        }
    }

    private func hasUnsavedDialerWork(_ session: DialerSession) -> Bool {
        if session.currentSaved || session.isViewingCompletedLead { return false }
        if session.selectedOutcome != nil { return true }
        guard let leadID = session.currentLeadID, let lead = dialerLead(for: leadID) else { return false }
        return session.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            != lead.conversationNotes().trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func endDialerSession() {
        persistDialerDailyStats()
        dialerSession = nil
    }

    func toggleDialerPause() {
        guard var session = dialerSession else { return }
        session.isPaused.toggle()
        dialerSession = session
    }

    func selectDialerOutcome(_ outcome: CallOutcome) {
        guard var session = dialerSession, !session.isPaused, !session.isViewingCompletedLead else { return }
        session.selectedOutcome = outcome
        session.currentSaved = false
        dialerSession = session
    }

    func updateDialerNotes(_ notes: String) {
        guard var session = dialerSession else { return }
        let previous = session.notes
        session.notes = notes
        if notes != previous, !session.isViewingCompletedLead {
            session.currentSaved = false
        }
        dialerSession = session
        if let leadID = session.currentLeadID {
            updateNotes(notes, for: leadID)
        }
    }

    func recordDialerCallAttempt() {
        syncDialerDailyStatsForCurrentDay()
        guard var session = dialerSession, let leadID = session.currentLeadID, !session.isViewingCompletedLead else { return }
        if session.lastCallLeadID != leadID {
            session.attempted += 1
            session.lastCallLeadID = leadID
            dialerSession = session
            persistDialerDailyStats()
        }
    }

    func saveDialerOutcome() {
        syncDialerDailyStatsForCurrentDay()
        guard var session = dialerSession, let leadID = session.currentLeadID else {
            lastError = DialerError.noActiveLead.localizedDescription
            return
        }
        if session.isViewingCompletedLead {
            return
        }
        guard let outcome = session.selectedOutcome else {
            lastError = DialerError.missingOutcome.localizedDescription
            return
        }
        let notes = session.notes
        if outcome.requiresFollowUpPrompt {
            pendingFollowUp = PendingOutcomeFollowUp(
                leadID: leadID,
                kind: outcome == .interested ? .interestedPreview : .requestedCallback,
                outreachAlreadySaved: !usesCallQueueAPI,
                outcomeID: outcomeID(for: leadID, outcome: outcome),
                extraNotes: notes,
                occurredAt: Date()
            )
            session.currentSaved = false
            dialerSession = session
            if !usesCallQueueAPI {
                persistDialerOutcomeInBackground(leadID: leadID, outcome: outcome, extraNotes: notes)
            }
            return
        }

        let alreadyCompleted = session.completedIDs.contains(leadID)
        session.currentSaved = true
        session.completedOutcomes[leadID] = outcome.rawValue
        if !alreadyCompleted {
            session.completedIDs.append(leadID)
            if outcome.countsAsReached {
                session.reached += 1
            }
            if outcome == .interested {
                session.interested += 1
            }
        }
        dialerSession = session
        lastError = nil
        persistDialerDailyStats()
        refreshDialerQueuePreservingSession()
        persistDialerOutcomeInBackground(leadID: leadID, outcome: outcome, extraNotes: notes)
    }

    func saveAndAdvanceDialer() {
        saveDialerOutcome()
        if pendingFollowUp != nil {
            return
        }
        if callQueueSettings.automaticAdvancement {
            advanceDialer(requireSaved: true)
        }
    }

    func requestDialerAdvance() {
        guard let session = dialerSession else { return }
        if session.currentSaved {
            advanceDialer(requireSaved: true)
            return
        }
        if session.selectedOutcome == nil {
            lastError = "Save the outreach outcome before moving to the next lead."
            return
        }
        saveAndAdvanceDialer()
    }

    private func persistDialerOutcomeInBackground(leadID: String, outcome: CallOutcome, extraNotes: String) {
        Task {
            do {
                try await persistSavedDialerOutcome(leadID: leadID, outcome: outcome, extraNotes: extraNotes)
            } catch {
                lastError = "Could not save the outreach outcome. \(error.localizedDescription)"
            }
        }
    }

    private func persistSavedDialerOutcome(leadID: String, outcome: CallOutcome, extraNotes: String) async throws {
        #if DEBUG
        if let raw = ProcessInfo.processInfo.environment["LEADFORGE_MOCK_SAVE_DELAY_MS"],
           let delay = Int(raw), delay > 0 {
            try await Task.sleep(for: .milliseconds(delay))
        }
        if ProcessInfo.processInfo.environment["LEADFORGE_MOCK_SAVE_FAIL"] == "1" {
            throw DialerError.backgroundSaveFailed
        }
        #endif
        if usesCallQueueAPI {
            try await recordServerCallOutcome(
                leadID: leadID,
                outcome: outcome,
                extraNotes: extraNotes,
                email: nil,
                contactName: nil,
                callbackAt: nil
            )
            return
        }
        try await persistOutreachAction(
            for: leadID,
            actionType: outcome.persistedActionType,
            notes: outcome.persistedNotes(extra: extraNotes)
        )
        if let status = outcome.resultingStatus {
            let lead = store.leads.first { $0.id == leadID } ?? store.archivedLeads.first { $0.id == leadID }
            try await store.updateOutreachState(
                leadID: leadID,
                status: status,
                nextAction: outcome == .interested ? .sendWebsiteAudit : lead?.nextAction,
                followUpDate: lead?.followUpDate
            )
        }
    }

    func advanceDialer(requireSaved: Bool) {
        guard var session = dialerSession else { return }
        if requireSaved && !session.currentSaved && !session.isViewingCompletedLead {
            lastError = "Save the outreach outcome before moving to the next lead."
            return
        }
        lastError = nil
        if let nextOpen = nextOpenDialerIndex(after: session.currentIndex, in: session) {
            session.currentIndex = nextOpen
        } else if session.currentIndex + 1 < session.leadIDs.count {
            session.currentIndex += 1
        }
        if let currentID = session.currentLeadID, !session.completedIDs.contains(currentID) {
            session.activeLeadID = currentID
        }
        applyDialerViewingState(&session)
        dialerSession = session
        if let currentID = session.currentLeadID {
            selectLead(currentID)
        }
        loadDialerNotesFromCurrentLead()
    }

    func skipDialerLead() {
        guard var session = dialerSession, let leadID = session.currentLeadID else { return }
        if !session.skippedIDs.contains(leadID) {
            session.skippedIDs.append(leadID)
        }
        if let nextOpen = nextOpenDialerIndex(after: session.currentIndex, in: session) {
            session.currentIndex = nextOpen
        } else if session.currentIndex + 1 < session.leadIDs.count {
            session.currentIndex += 1
        } else if let nextRemaining = session.leadIDs.first(where: { id in
            !session.completedIDs.contains(id) && id != leadID
        }), let index = session.leadIDs.firstIndex(of: nextRemaining) {
            session.currentIndex = index
        }
        if let currentID = session.currentLeadID, !session.completedIDs.contains(currentID) {
            session.activeLeadID = currentID
        }
        applyDialerViewingState(&session)
        lastError = nil
        dialerSession = session
        persistDialerDailyStats()
        if let currentID = session.currentLeadID {
            selectLead(currentID)
        }
        loadDialerNotesFromCurrentLead()
    }

    func previousDialerLead() {
        guard var session = dialerSession, session.currentIndex > 0 else { return }
        session.currentIndex -= 1
        if let currentID = session.currentLeadID, !session.completedIDs.contains(currentID) {
            session.activeLeadID = currentID
        }
        applyDialerViewingState(&session)
        lastError = nil
        dialerSession = session
        if let currentID = session.currentLeadID {
            selectLead(currentID)
        }
        loadDialerNotesFromCurrentLead()
    }

    func selectDialerLead(_ leadID: String) {
        guard var session = dialerSession, let index = session.leadIDs.firstIndex(of: leadID) else { return }
        session.currentIndex = index
        if !session.completedIDs.contains(leadID) {
            session.activeLeadID = leadID
        }
        applyDialerViewingState(&session)
        lastError = nil
        dialerSession = session
        selectLead(leadID)
        loadDialerNotesFromCurrentLead()
    }

    func dialerLead(for id: String) -> Business? {
        store.leads.first { $0.id == id }
    }

    private func loadDialerNotesFromCurrentLead() {
        guard var session = dialerSession, let leadID = session.currentLeadID else { return }
        session.notes = dialerLead(for: leadID)?.conversationNotes() ?? ""
        dialerSession = session
    }

    func updateOutreachAction(
        for leadID: String,
        actionID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date
    ) {
        store.updateOutreachAction(
            leadID: leadID,
            actionID: actionID,
            actionType: actionType,
            notes: notes,
            occurredAt: occurredAt
        )
    }

    func deleteOutreachAction(for leadID: String, actionID: String) {
        store.deleteOutreachAction(leadID: leadID, actionID: actionID)
    }

    func archiveLead(_ leadID: String) {
        store.archiveLead(leadID: leadID)
        selectedLeadIDs.remove(leadID)
    }

    func unarchiveLead(_ leadID: String) {
        store.unarchiveLead(leadID: leadID)
    }

    func refreshArchivedLeads() async {
        do {
            try await store.refreshArchivedLeads()
        } catch {
            lastError = formatError(error)
        }
    }

    enum DialerError: LocalizedError {
        case noActiveLead
        case missingOutcome
        case invalidEmail
        case invalidPhone
        case phoneStillInvalid
        case backgroundSaveFailed

        var errorDescription: String? {
            switch self {
            case .noActiveLead: return "No lead is selected in the Power Dialer."
            case .missingOutcome: return "Choose a call outcome before saving."
            case .invalidEmail: return "Enter a confirmed email address before creating the preview reminder."
            case .invalidPhone: return "Enter a corrected phone number."
            case .phoneStillInvalid: return "The API still marks this phone invalid. Save a different number."
            case .backgroundSaveFailed: return "The mock save was set to fail."
            }
        }
    }

    func markDialerFollowUpComplete() {
        guard var session = dialerSession, let leadID = session.currentLeadID else { return }
        session.currentSaved = true
        if let outcome = session.selectedOutcome {
            session.completedOutcomes[leadID] = outcome.rawValue
        }
        if !session.completedIDs.contains(leadID) {
            session.completedIDs.append(leadID)
            if session.selectedOutcome?.countsAsReached == true || pendingFollowUp == nil {
                session.reached += 1
            }
            if session.selectedOutcome == .interested {
                session.interested += 1
            }
        }
        dialerSession = session
        persistDialerDailyStats()
    }

    func syncDialerDailyStatsForCurrentDay() {
        let today = DialerDailyStatsStore.todayKey()
        guard var session = dialerSession else { return }
        if let stored = DialerDailyStatsStore.loadStored(),
           stored.day == today,
           stored.timeZone == DialerDailyStats.calendarTimeZoneIdentifier {
            return
        }
        if DialerDailyStatsStore.loadStored() != nil {
            session.attempted = 0
            session.reached = 0
            session.interested = 0
            session.completedIDs = []
            session.skippedIDs = []
            session.completedOutcomes = [:]
            session.activeLeadID = session.currentLeadID
            session.currentSaved = false
            session.selectedOutcome = nil
            dialerSession = session
        }
        persistDialerDailyStats()
    }

    private func applyDialerViewingState(_ session: inout DialerSession) {
        guard let leadID = session.currentLeadID else {
            session.selectedOutcome = nil
            session.currentSaved = false
            return
        }
        if session.completedIDs.contains(leadID) {
            session.currentSaved = true
            session.selectedOutcome = recordedDialerOutcome(for: leadID, session: session)
            return
        }
        session.activeLeadID = leadID
        session.selectedOutcome = nil
        session.currentSaved = false
    }

    private func recordedDialerOutcome(for leadID: String, session: DialerSession) -> CallOutcome? {
        if let recorded = session.recordedOutcome(for: leadID) {
            return recorded
        }
        guard let lead = dialerLead(for: leadID) else { return nil }
        if let parsed = CallOutcome.parse(lastOutcome: lead.lastOutcomeRaw) {
            return parsed
        }
        for action in lead.outreachHistory.reversed() {
            if let parsed = CallOutcome.parse(from: action) {
                return parsed
            }
        }
        return nil
    }

    private func hydrateCompletedDialerOutcomes(_ session: inout DialerSession) {
        for leadID in session.completedIDs where session.completedOutcomes[leadID] == nil {
            if let outcome = recordedDialerOutcome(for: leadID, session: session) {
                session.completedOutcomes[leadID] = outcome.rawValue
            }
        }
    }

    private func nextOpenDialerIndex(after index: Int, in session: DialerSession) -> Int? {
        let start = index + 1
        guard start < session.leadIDs.count else { return nil }
        return session.leadIDs[start...].firstIndex(where: { !session.completedIDs.contains($0) })
    }

    private func persistDialerDailyStats() {
        guard let session = dialerSession else { return }
        let stats = DialerDailyStats(
            day: DialerDailyStatsStore.todayKey(),
            timeZone: DialerDailyStats.calendarTimeZoneIdentifier,
            attempted: session.attempted,
            reached: session.reached,
            interested: session.interested,
            remainingCount: session.remainingCount,
            completedIDs: session.completedIDs,
            skippedIDs: session.skippedIDs,
            completedOutcomes: session.completedOutcomes
        )
        DialerDailyStatsStore.save(stats)
    }

    private func outcomeID(for leadID: String, outcome: CallOutcome) -> String {
        let key = "\(leadID)|\(outcome.rawValue)"
        if let existing = outcomeAttemptIDs[key] {
            return existing
        }
        let created = UUID().uuidString
        outcomeAttemptIDs[key] = created
        return created
    }

    private func recordServerCallOutcome(
        leadID: String,
        outcome: CallOutcome,
        extraNotes: String,
        email: String?,
        contactName: String?,
        callbackAt: Date?
    ) async throws {
        isSavingOutreach = true
        defer { isSavingOutreach = false }
        let occurredAt = pendingFollowUp?.occurredAt ?? Date()
        try await store.recordCallOutcome(
            leadID: leadID,
            outcome: outcome,
            outcomeID: pendingFollowUp?.outcomeID ?? outcomeID(for: leadID, outcome: outcome),
            notes: extraNotes,
            occurredAt: occurredAt,
            email: email,
            contactName: contactName,
            callbackAt: callbackAt,
            cooldownHours: nil
        )
        outcomeAttemptIDs["\(leadID)|\(outcome.rawValue)"] = nil
        try? await refreshCallQueues()
    }

    private func loadServerCallSettings() async {
        do {
            guard let remote = try await store.fetchServerCallSettings() else { return }
            callQueueSettings.noAnswerHours = remote.noAnswerCooldownHours
            callQueueSettings.voicemailHours = remote.voicemailCooldownHours
            callQueueSettings.maxUnansweredAttempts = remote.maxUnansweredAttempts
            callQueueSettings.save()
        } catch {
            lastError = formatError(error)
        }
    }

    private func formatError(_ error: Error) -> String {
        if let decodingError = error as? DecodingError {
            return "Could not read API response: \(decodingError.localizedDescription)"
        }
        if let apiError = error as? LeadFinderAPIClient.APIError {
            switch apiError {
            case .network(let underlying):
                return underlying.localizedDescription
            case .notFound:
                return "Resource not found."
            case .server(let message):
                return message.isEmpty ? "Server error." : message
            case .validation(let message):
                return message.isEmpty ? "Validation error." : message
            case .searchFailed(let message):
                return message
            }
        }
        return error.localizedDescription
    }
}

extension AppViewModel {
    static func preview() -> AppViewModel {
        let store = MockLeadStore()
        #if DEBUG
        let unverified = ProcessInfo.processInfo.environment["LEADFORGE_MOCK_UNVERIFIED"]
        if unverified == "1", let leadID = store.leads.first(where: { !$0.archived })?.id {
            store.markLeadUnverifiedForDebug(leadID)
        }
        #endif
        return AppViewModel(mockStore: store)
    }
}
