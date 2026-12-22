import Foundation

@MainActor
protocol LeadStore: AnyObject {
    var leads: [Business] { get }
    var archivedLeads: [Business] { get }
    var searchHistory: [SearchHistoryEntry] { get }
    var pendingSearch: PendingSearchEntry? { get }
    var isSearching: Bool { get }

    var filters: LeadFilters { get set }
    var sortOption: LeadSortOption { get set }
    var selectedLeadID: String? { get set }
    var searchForm: SearchFormState { get set }
    var placesUsage: PlacesUsage? { get }

    var filteredLeads: [Business] { get }
    var selectedLead: Business? { get }

    func refreshLeads() async throws
    func refreshArchivedLeads() async throws
    func loadSearchHistory() async throws
    func refreshPlacesUsage() async
    func ensureSelection()
    func runSearch() async throws
    func clearFilters()
    func applyHistory(_ entry: SearchHistoryEntry)

    func updatePriority(leadID: String, priority: Priority)
    func updateNotes(leadID: String, notes: String)
    func updateOutreachState(leadID: String, status: OutreachStatus, nextAction: NextAction?, followUpDate: Date?)
    func logOutreachAction(
        leadID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date
    )
    func updateOutreachAction(
        leadID: String,
        actionID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date
    )
    func deleteOutreachAction(leadID: String, actionID: String)
    func archiveLead(leadID: String)
    func unarchiveLead(leadID: String)
}
