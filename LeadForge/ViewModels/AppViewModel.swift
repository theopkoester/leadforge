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
        store.leads.filter { lead in
            !lead.archived && !lead.contacted && !(lead.phone ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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
    var isSearching: Bool { store.isSearching }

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
        if let leadID {
            selectedLeadIDs = [leadID]
        } else {
            selectedLeadIDs = []
        }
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

    func applyNewLeadsView() {
        clearFilters()
        filters.contacted = false
    }

    func applyHotLeadsView() {
        clearFilters()
        filters.priorityScore = .high
        filters.contacted = false
    }

    func applyFollowUpView() {
        clearFilters()
        filters.contacted = true
    }

    func updatePriority(_ priority: Priority, for leadID: String) {
        store.updatePriority(leadID: leadID, priority: priority)
    }

    func updateNotes(_ notes: String, for leadID: String) {
        store.updateNotes(leadID: leadID, notes: notes)
    }

    func updateOutreachState(for leadID: String, status: OutreachStatus, nextAction: NextAction?, followUpDate: Date?) {
        store.updateOutreachState(leadID: leadID, status: status, nextAction: nextAction, followUpDate: followUpDate)
    }

    func logOutreachAction(
        for leadID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date = Date()
    ) {
        store.logOutreachAction(
            leadID: leadID,
            actionType: actionType,
            notes: notes,
            occurredAt: occurredAt
        )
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
        AppViewModel(mockStore: MockLeadStore())
    }
}
