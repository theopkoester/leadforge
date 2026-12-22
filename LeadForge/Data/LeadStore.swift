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
    var usesCallQueueAPI: Bool { get }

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
    func updateOutreachState(leadID: String, status: OutreachStatus, nextAction: NextAction?, followUpDate: Date?) async throws
    func probeCallQueueAPI() async
    func updateLeadContact(
        leadID: String,
        phone: String?,
        email: String?,
        contactName: String?
    ) async throws
    func recordCallOutcome(
        leadID: String,
        outcome: CallOutcome,
        outcomeID: String,
        notes: String,
        occurredAt: Date,
        email: String?,
        contactName: String?,
        callbackAt: Date?,
        cooldownHours: Int?
    ) async throws
    func fetchCallQueue(category: CallQueueCategory, overrideEarly: Bool) async throws -> [Business]
    func reactivateCallLead(leadID: String) async throws
    func fetchServerCallSettings() async throws -> CallingSettingsDTO?
    func saveServerCallSettings(_ settings: CallQueueSettings) async throws
    func logOutreachAction(
        leadID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date
    ) async throws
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
