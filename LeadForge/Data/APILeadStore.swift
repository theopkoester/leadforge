import Foundation
import Observation

@MainActor
@Observable
final class APILeadStore: LeadStore {
    private let apiClient: LeadFinderAPIClient

    var leads: [Business] = []
    var archivedLeads: [Business] = []
    var searchHistory: [SearchHistoryEntry] = []
    var pendingSearch: PendingSearchEntry?
    var isSearching: Bool = false

    var filters: LeadFilters = LeadFilters()
    var sortOption: LeadSortOption = .recommended
    var selectedLeadID: String?
    var searchForm: SearchFormState = SearchFormState()
    var placesUsage: PlacesUsage?

    private var leadWriteGeneration: [String: UInt64] = [:]

    init(apiClient: LeadFinderAPIClient = LeadFinderAPIClient()) {
        self.apiClient = apiClient
    }

    var filteredLeads: [Business] {
        let filtered = LeadFiltering.apply(leads, filters: filters)
        return LeadSorting.sorted(filtered, by: sortOption)
    }

    var selectedLead: Business? {
        guard let selectedLeadID else { return filteredLeads.first }
        return leads.first { $0.id == selectedLeadID }
            ?? archivedLeads.first { $0.id == selectedLeadID }
            ?? filteredLeads.first
    }

    func ensureSelection() {
        if let selectedLeadID,
           filteredLeads.contains(where: { $0.id == selectedLeadID }) {
            return
        }
        selectedLeadID = filteredLeads.first?.id
    }

    func refreshLeads() async throws {
        let apiFilters = LeadFilters(archived: filters.archived ?? false)
        let dtos = try await apiClient.fetchAllLeads(filters: apiFilters)
        leads = dtos.map { LeadMapper.mapLead($0) }
        ensureSelection()
    }

    func refreshArchivedLeads() async throws {
        let apiFilters = LeadFilters(archived: true)
        let dtos = try await apiClient.fetchAllLeads(filters: apiFilters)
        archivedLeads = dtos.map { LeadMapper.mapLead($0) }
    }

    func loadSearchHistory() async throws {
        let dtos = try await apiClient.fetchAllSearches()
        searchHistory = dtos.map { LeadMapper.mapSearch($0) }
    }

    func refreshPlacesUsage() async {
        do {
            placesUsage = PlacesUsage(dto: try await apiClient.fetchPlacesUsage())
        } catch {
            // Keep the last count when the usage request fails.
        }
    }

    func runSearch() async throws {
        let keyword = searchForm.keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = searchForm.city.trimmingCharacters(in: .whitespacesAndNewlines)
        let state = searchForm.state.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !keyword.isEmpty, !city.isEmpty, !state.isEmpty else { return }

        // Production searches use Google and omit limit so the API returns every result Google provides.
        searchForm.useSampleData = false

        pendingSearch = PendingSearchEntry(
            keyword: keyword,
            city: city,
            state: state,
            limit: searchForm.limit,
            useSampleData: false
        )
        isSearching = true

        filters.searchKeyword = keyword
        filters.city = city
        filters.state = state

        do {
            let createReq = SearchCreateRequest(
                keyword: keyword,
                city: city,
                state: state,
                limit: nil,
                useSampleData: false
            )
            let created = try await apiClient.createSearch(createReq)
            let completed = try await apiClient.waitForSearch(id: created.id)

            try await mergeSearchLeads(searchId: completed.id)

            let entry = LeadMapper.mapSearch(completed)
            upsertHistory(entry)
            try? await loadSearchHistory()

            pendingSearch = nil
            isSearching = false
            searchForm.keyword = ""
            ensureSelection()
            await refreshPlacesUsage()
        } catch {
            pendingSearch = nil
            isSearching = false
            await refreshPlacesUsage()
            throw error
        }
    }

    private func mergeSearchLeads(searchId: String) async throws {
        var searchFilters = LeadFilters(archived: false)
        searchFilters.searchId = searchId
        let dtos = try await apiClient.fetchAllLeads(filters: searchFilters)
        let newLeads = dtos.map { LeadMapper.mapLead($0) }
        let existingKeys = Set(leads.filter { !$0.archived }.map(\.dedupeKey))
        var merged = leads.filter { lead in
            if lead.archived { return true }
            return !newLeads.contains { $0.dedupeKey == lead.dedupeKey }
        }
        merged.append(contentsOf: newLeads.filter { !existingKeys.contains($0.dedupeKey) })
        leads = merged
        ensureSelection()
    }

    private func upsertHistory(_ entry: SearchHistoryEntry) {
        if let index = searchHistory.firstIndex(where: {
            $0.keyword == entry.keyword &&
            $0.city == entry.city &&
            $0.state == entry.state &&
            $0.useSampleData == entry.useSampleData
        }) {
            searchHistory[index] = entry
            let updated = searchHistory.remove(at: index)
            searchHistory.insert(updated, at: 0)
        } else {
            searchHistory.insert(entry, at: 0)
        }
    }

    func clearFilters() {
        filters = LeadFilters(
            searchKeyword: filters.searchKeyword,
            city: filters.city,
            state: filters.state
        )
        ensureSelection()
    }

    func applyHistory(_ entry: SearchHistoryEntry) {
        searchForm.keyword = entry.keyword
        searchForm.city = entry.city
        searchForm.state = entry.state
        searchForm.limit = entry.limit
        searchForm.useSampleData = false

        filters.searchKeyword = entry.keyword
        filters.city = entry.city
        filters.state = entry.state
        ensureSelection()
    }

    func updatePriority(leadID: String, priority: Priority) {
        let generation = beginLeadWrite(for: leadID)
        mutateLead(leadID) { lead in
            lead.priorityScore = priority
            lead.manualPriority = true
        }

        Task {
            do {
                let patch = LeadPatch(priorityScore: priority.rawValue, manualPriority: true)
                let updated = try await apiClient.patchLead(id: leadID, patch: patch)
                applyMappedLeadIfCurrent(updated, leadID: leadID, generation: generation)
            } catch {
                print("APILeadStore.updatePriority failed:", error)
            }
        }
    }

    func updateNotes(leadID: String, notes: String) {
        let parsedNotes = notes
            .split(separator: ";")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let generation = beginLeadWrite(for: leadID)
        mutateLead(leadID) { lead in
            lead.notes = parsedNotes
        }

        Task {
            do {
                let patch = LeadPatch(notes: parsedNotes)
                let updated = try await apiClient.patchLead(id: leadID, patch: patch)
                applyMappedLeadIfCurrent(updated, leadID: leadID, generation: generation)
            } catch {
                print("APILeadStore.updateNotes failed:", error)
            }
        }
    }

    func updateOutreachState(
        leadID: String,
        status: OutreachStatus,
        nextAction: NextAction?,
        followUpDate: Date?
    ) {
        let generation = beginLeadWrite(for: leadID)
        mutateLead(leadID) { lead in
            lead.outreachStatus = status
            lead.nextAction = nextAction
            lead.followUpDate = followUpDate
            if status == .contacted {
                lead.contacted = true
            } else if status == .new {
                lead.recomputeContactStateFromHistory()
            }
        }

        let contacted = leads.first(where: { $0.id == leadID })?.contacted

        Task {
            do {
                let patch = LeadPatch(
                    outreachStatus: status.rawValue,
                    contacted: contacted,
                    nextAction: nextAction?.rawValue,
                    followUpDate: followUpDate
                )
                let updated = try await apiClient.patchLead(id: leadID, patch: patch)
                applyMappedLeadIfCurrent(updated, leadID: leadID, generation: generation)
            } catch {
                print("APILeadStore.updateOutreachState failed:", error)
            }
        }
    }

    func logOutreachAction(
        leadID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date
    ) {
        let generation = beginLeadWrite(for: leadID)
        mutateLead(leadID) { lead in
            let placeholder = OutreachAction(
                apiActionId: UUID().uuidString,
                actionType: actionType,
                notes: notes,
                occurredAt: occurredAt
            )
            lead.outreachHistory.append(placeholder)
            applyOutreachSideEffects(to: &lead, actionType: actionType)
        }

        Task {
            do {
                let req = OutreachActionCreateRequest(
                    actionType: actionType.rawValue,
                    notes: notes,
                    occurredAt: occurredAt,
                    actionId: nil
                )
                let updated = try await apiClient.addOutreachAction(leadId: leadID, payload: req)
                applyMappedLeadIfCurrent(updated, leadID: leadID, generation: generation)
            } catch {
                print("APILeadStore.logOutreachAction failed:", error)
            }
        }
    }

    func updateOutreachAction(
        leadID: String,
        actionID: String,
        actionType: OutreachActionType,
        notes: String,
        occurredAt: Date
    ) {
        let generation = beginLeadWrite(for: leadID)
        mutateLead(leadID) { lead in
            if let index = lead.outreachHistory.firstIndex(where: { $0.apiActionId == actionID }) {
                lead.outreachHistory[index].actionType = actionType
                lead.outreachHistory[index].notes = notes
                lead.outreachHistory[index].occurredAt = occurredAt
                lead.outreachHistory.sort { $0.occurredAt < $1.occurredAt }
                lead.recomputeContactStateFromHistory()
            }
        }

        Task {
            do {
                let req = OutreachActionUpdateRequest(
                    actionType: actionType.rawValue,
                    notes: notes,
                    occurredAt: occurredAt
                )
                let updated = try await apiClient.updateOutreachAction(
                    leadId: leadID,
                    actionId: actionID,
                    payload: req
                )
                applyMappedLeadIfCurrent(updated, leadID: leadID, generation: generation)
            } catch {
                print("APILeadStore.updateOutreachAction failed:", error)
            }
        }
    }

    func deleteOutreachAction(leadID: String, actionID: String) {
        let generation = beginLeadWrite(for: leadID)
        mutateLead(leadID) { lead in
            lead.outreachHistory.removeAll { $0.apiActionId == actionID }
            lead.recomputeContactStateFromHistory()
        }

        Task {
            do {
                let updated = try await apiClient.deleteOutreachAction(
                    leadId: leadID,
                    actionId: actionID
                )
                applyMappedLeadIfCurrent(updated, leadID: leadID, generation: generation)

                if selectedLeadID == leadID {
                    ensureSelection()
                }
            } catch {
                print("APILeadStore.deleteOutreachAction failed:", error)
            }
        }
    }

    func archiveLead(leadID: String) {
        let generation = beginLeadWrite(for: leadID)
        mutateLead(leadID) { lead in
            lead.archived = true
            lead.archivedAt = Date()
        }
        if let archived = leads.first(where: { $0.id == leadID }),
           !archivedLeads.contains(where: { $0.id == leadID }) {
            archivedLeads.insert(archived, at: 0)
        }

        Task {
            do {
                let patch = LeadPatch(archived: true)
                let updated = try await apiClient.patchLead(id: leadID, patch: patch)
                applyMappedLeadIfCurrent(updated, leadID: leadID, generation: generation)

                if selectedLeadID == leadID {
                    ensureSelection()
                }
            } catch {
                print("APILeadStore.archiveLead failed:", error)
            }
        }
    }

    func unarchiveLead(leadID: String) {
        let generation = beginLeadWrite(for: leadID)
        if let index = archivedLeads.firstIndex(where: { $0.id == leadID }) {
            var restored = archivedLeads.remove(at: index)
            restored.archived = false
            restored.archivedAt = nil
            upsertMappedLead(restored)
        }

        Task {
            do {
                let patch = LeadPatch(archived: false)
                let updated = try await apiClient.patchLead(id: leadID, patch: patch)
                applyMappedLeadIfCurrent(updated, leadID: leadID, generation: generation)
            } catch {
                print("APILeadStore.unarchiveLead failed:", error)
            }
        }
    }

    private func beginLeadWrite(for leadID: String) -> UInt64 {
        let next = (leadWriteGeneration[leadID] ?? 0) + 1
        leadWriteGeneration[leadID] = next
        return next
    }

    private func applyMappedLeadIfCurrent(_ dto: LeadDTO, leadID: String, generation: UInt64) {
        guard leadWriteGeneration[leadID] == generation else { return }
        upsertMappedLead(LeadMapper.mapLead(dto))
    }

    private func mutateLead(_ leadID: String, _ transform: (inout Business) -> Void) {
        guard let index = leads.firstIndex(where: { $0.id == leadID }) else { return }
        transform(&leads[index])
    }

    private func upsertMappedLead(_ updated: Business) {
        if let index = leads.firstIndex(where: { $0.id == updated.id }) {
            leads[index] = updated
        } else {
            leads.append(updated)
        }
        ensureSelection()
    }

    private func applyOutreachSideEffects(to lead: inout Business, actionType: OutreachActionType) {
        if OutreachActionType.contactActions.contains(actionType) {
            lead.contacted = true
            lead.outreachStatus = .contacted
        } else if actionType == .followUpScheduled {
            lead.outreachStatus = .followUpScheduled
        }
    }
}
