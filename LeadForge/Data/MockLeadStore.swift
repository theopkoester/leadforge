import Foundation
import Observation

@MainActor
@Observable
final class MockLeadStore: LeadStore {
    private(set) var leads: [Business] = SampleData.seededLeads()
    var archivedLeads: [Business] {
        leads.filter(\.archived)
    }
    private(set) var searchHistory: [SearchHistoryEntry] = SampleData.defaultSearchHistory
    private(set) var pendingSearch: PendingSearchEntry?
    private(set) var isSearching = false

    var filters = LeadFilters()
    var sortOption: LeadSortOption = .recommended
    var selectedLeadID: String?
    var searchForm = SearchFormState()
    var placesUsage: PlacesUsage?
    var usesCallQueueAPI: Bool { false }
    var maxConcurrentSearches = 0
    private var activeSearchCount = 0

    var filteredLeads: [Business] {
        let filtered = LeadFiltering.apply(leads, filters: filters)
        return LeadSorting.sorted(filtered, by: sortOption)
    }

    var selectedLead: Business? {
        guard let selectedLeadID else { return filteredLeads.first }
        return leads.first { $0.id == selectedLeadID } ?? filteredLeads.first
    }

    func refreshLeads() async throws {
        leads = leads
    }

    func refreshArchivedLeads() async throws {}

    func loadSearchHistory() async throws {}

    func refreshPlacesUsage() async {}

    func ensureSelection() {
        if let selectedLeadID, filteredLeads.contains(where: { $0.id == selectedLeadID }) {
            return
        }
        self.selectedLeadID = filteredLeads.first?.id
    }

    func runSearch() async throws {
        await runMockSearch()
    }

    @MainActor
    func runMockSearch() async {
        let keyword = searchForm.keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = searchForm.city.trimmingCharacters(in: .whitespacesAndNewlines)
        let state = searchForm.state.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !keyword.isEmpty, !city.isEmpty, !state.isEmpty else { return }

        pendingSearch = PendingSearchEntry(
            keyword: keyword,
            city: city,
            state: state,
            limit: searchForm.limit,
            useSampleData: searchForm.useSampleData
        )
        isSearching = true
        activeSearchCount += 1
        maxConcurrentSearches = max(maxConcurrentSearches, activeSearchCount)
        filters.searchKeyword = keyword
        filters.city = city
        filters.state = state

        let delayMS = Int(ProcessInfo.processInfo.environment["LEADFORGE_MOCK_SEARCH_DELAY_MS"] ?? "") ?? 500
        try? await Task.sleep(for: .milliseconds(delayMS))

        let newLeads = SampleData.makeLeads(keyword: keyword, city: city, state: state, limit: searchForm.limit)
        let existingKeys = Set(leads.filter { !$0.archived }.map(\.dedupeKey))
        var merged = leads.filter { lead in
            if lead.archived { return true }
            return !newLeads.contains { $0.dedupeKey == lead.dedupeKey }
        }
        merged.append(contentsOf: newLeads.filter { !existingKeys.contains($0.dedupeKey) })

        leads = merged
        upsertHistory(keyword: keyword, city: city, state: state, resultCount: newLeads.count)
        pendingSearch = nil
        isSearching = false
        activeSearchCount = max(activeSearchCount - 1, 0)
        searchForm.keyword = ""
        ensureSelection()
    }

    func clearFilters() {
        filters = LeadFilters()
        ensureSelection()
    }

    func applyHistory(_ entry: SearchHistoryEntry) {
        searchForm.keyword = entry.keyword
        searchForm.city = entry.city
        searchForm.state = entry.state
        searchForm.limit = entry.limit
        searchForm.useSampleData = entry.useSampleData
        filters.searchKeyword = entry.keyword
        filters.city = entry.city
        filters.state = entry.state
        ensureSelection()
    }

    func updatePriority(leadID: String, priority: Priority) {
        mutateLead(leadID) { lead in
            lead.priorityScore = priority
            lead.manualPriority = true
        }
    }

    func updateNotes(leadID: String, notes: String) {
        mutateLead(leadID) { lead in
            lead.notes = notes
                .split(separator: ";")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
    }

    func updateOutreachState(leadID: String, status: OutreachStatus, nextAction: NextAction?, followUpDate: Date?) async throws {
        mutateLead(leadID) { lead in
            lead.outreachStatus = status
            lead.nextAction = nextAction
            lead.followUpDate = followUpDate
            if status == .contacted {
                lead.contacted = true
            }
        }
    }

    func probeCallQueueAPI() async {}

    func updateLeadContact(
        leadID: String,
        phone: String?,
        email: String?,
        contactName: String?
    ) async throws {
        mutateLead(leadID) { lead in
            if let phone { lead.phone = phone }
            if let email { lead.email = email }
            if let contactName { lead.contactName = contactName }
        }
    }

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
    ) async throws {
        throw LeadFinderAPIClient.APIError.validation(
            message: "The mock store does not record server call outcomes."
        )
    }

    func fetchCallQueue(category: CallQueueCategory, overrideEarly: Bool) async throws -> [Business] {
        throw LeadFinderAPIClient.APIError.notFound
    }

    func reactivateCallLead(leadID: String) async throws {
        try await updateOutreachState(
            leadID: leadID,
            status: .contacted,
            nextAction: .callDecisionMaker,
            followUpDate: nil
        )
    }

    func fetchServerCallSettings() async throws -> CallingSettingsDTO? { nil }

    func saveServerCallSettings(_ settings: CallQueueSettings) async throws {}

    func logOutreachAction(
        leadID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date = Date()
    ) async throws {
        mutateLead(leadID) { lead in
            lead.outreachHistory.append(
                OutreachAction(
                    apiActionId: UUID().uuidString,
                    actionType: actionType,
                    notes: notes,
                    occurredAt: occurredAt
                )
            )
            applyOutreachSideEffects(to: &lead, actionType: actionType)
        }
    }

    func updateOutreachAction(
        leadID: String,
        actionID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date
    ) {
        mutateLead(leadID) { lead in
            guard let index = lead.outreachHistory.firstIndex(where: { $0.apiActionId == actionID || $0.id.uuidString == actionID }) else { return }
            lead.outreachHistory[index].actionType = actionType
            lead.outreachHistory[index].notes = notes
            lead.outreachHistory[index].occurredAt = occurredAt
            lead.outreachHistory.sort { $0.occurredAt < $1.occurredAt }
            lead.recomputeContactStateFromHistory()
        }
    }

    func deleteOutreachAction(leadID: String, actionID: String) {
        mutateLead(leadID) { lead in
            lead.outreachHistory.removeAll { $0.apiActionId == actionID || $0.id.uuidString == actionID }
            lead.recomputeContactStateFromHistory()
        }
    }

    private func applyOutreachSideEffects(to lead: inout Business, actionType: OutreachActionType) {
        if OutreachActionType.contactActions.contains(actionType) {
            lead.contacted = true
            lead.outreachStatus = .contacted
        } else if actionType == .followUpScheduled {
            lead.outreachStatus = .followUpScheduled
        }
    }

    func archiveLead(leadID: String) {
        mutateLead(leadID) { lead in
            lead.archived = true
            lead.archivedAt = Date()
        }
        if selectedLeadID == leadID {
            selectedLeadID = filteredLeads.first?.id
        }
    }

    func unarchiveLead(leadID: String) {
        mutateLead(leadID) { lead in
            lead.archived = false
            lead.archivedAt = nil
        }
        ensureSelection()
    }

    private func mutateLead(_ leadID: String, _ transform: (inout Business) -> Void) {
        guard let index = leads.firstIndex(where: { $0.id == leadID }) else { return }
        transform(&leads[index])
    }

    #if DEBUG
    func markLeadUnverifiedForDebug(_ leadID: String) {
        mutateLead(leadID) { lead in
            lead.websiteURL = nil
            lead.websiteAnalysis = WebsiteAnalysis(
                hasWebsite: false,
                websiteType: .unverified,
                loadError: "Bot block or challenge"
            )
        }
    }
    #endif

    private func upsertHistory(keyword: String, city: String, state: String, resultCount: Int) {
        if let index = searchHistory.firstIndex(where: {
            $0.keyword == keyword && $0.city == city && $0.state == state && $0.useSampleData == searchForm.useSampleData
        }) {
            searchHistory[index].resultCount = resultCount
            searchHistory[index].searchedAt = Date()
            searchHistory[index].limit = searchForm.limit
            searchHistory[index].status = .completed
            searchHistory[index].errorMessage = nil
            let entry = searchHistory.remove(at: index)
            searchHistory.insert(entry, at: 0)
        } else {
            searchHistory.insert(
                SearchHistoryEntry(
                    keyword: keyword,
                    city: city,
                    state: state,
                    limit: searchForm.limit,
                    resultCount: resultCount,
                    useSampleData: searchForm.useSampleData,
                    searchedAt: Date(),
                    status: .completed
                ),
                at: 0
            )
        }
    }
}
