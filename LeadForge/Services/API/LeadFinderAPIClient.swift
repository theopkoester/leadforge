import Foundation

final actor LeadFinderAPIClient {
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(session: URLSession = .shared) {
        self.session = session

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom(APIDateDecoding.decodeDate)
        self.decoder = decoder

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
    }

    private func makeURL(path: String, queryItems: [URLQueryItem] = []) -> URL {
        var components = URLComponents(url: APIConfiguration.baseURL, resolvingAgainstBaseURL: false)!
        components.path = (components.path as NSString).appendingPathComponent(path).replacingOccurrences(of: "//", with: "/")
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        return components.url!
    }

    private struct APIErrorEnvelope: Decodable {
        let detail: String?
    }

    enum APIError: Error {
        case network(Error)
        case notFound
        case server(message: String)
        case validation(message: String)
        case searchFailed(message: String)
    }

    private func request<T: Decodable>(
        method: String,
        path: String,
        queryItems: [URLQueryItem] = [],
        body: (any Encodable)? = nil
    ) async throws -> T {
        let url = makeURL(path: path, queryItems: queryItems)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body {
            req.httpBody = try encoder.encode(AnyEncodable(body))
        }

        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse else {
                throw APIError.server(message: "Invalid response")
            }

            if (200..<300).contains(http.statusCode) {
                return try decoder.decode(T.self, from: data)
            }

            if http.statusCode == 404 {
                throw APIError.notFound
            }

            let msg = (try? decoder.decode(APIErrorEnvelope.self, from: data).detail) ?? String(data: data, encoding: .utf8) ?? ""
            if http.statusCode == 422 || http.statusCode == 400 {
                throw APIError.validation(message: msg)
            }
            throw APIError.server(message: msg)
        } catch let err as APIError {
            throw err
        } catch {
            throw APIError.network(error)
        }
    }

    private func requestVoid(
        method: String,
        path: String,
        queryItems: [URLQueryItem] = [],
        body: (any Encodable)? = nil
    ) async throws {
        _ = try await requestData(method: method, path: path, queryItems: queryItems, body: body)
    }

    private func requestData(
        method: String,
        path: String,
        queryItems: [URLQueryItem] = [],
        body: (any Encodable)? = nil
    ) async throws -> Data {
        let url = makeURL(path: path, queryItems: queryItems)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body {
            req.httpBody = try encoder.encode(AnyEncodable(body))
        }

        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse else {
                throw APIError.server(message: "Invalid response")
            }
            if (200..<300).contains(http.statusCode) {
                return data
            }
            if http.statusCode == 404 {
                throw APIError.notFound
            }
            let msg = (try? decoder.decode(APIErrorEnvelope.self, from: data).detail) ?? String(data: data, encoding: .utf8) ?? ""
            if http.statusCode == 422 || http.statusCode == 400 {
                throw APIError.validation(message: msg)
            }
            throw APIError.server(message: msg)
        } catch let err as APIError {
            throw err
        } catch {
            throw APIError.network(error)
        }
    }

    // MARK: - Health

    func healthCheck() async throws -> Bool {
        struct Health: Decodable { let status: String }
        _ = try await request(method: "GET", path: "health") as Health
        return true
    }

    // MARK: - Leads

    func fetchLeads(filters: LeadFilters, page: Int, pageSize: Int = APIConfiguration.defaultPageSize) async throws -> PaginatedResponse<LeadDTO> {
        // V1 strategy: let the server do minimal filtering; UI will handle full filtering/sorting.
        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "page_size", value: String(pageSize)),
            URLQueryItem(name: "archived", value: String(filters.archived ?? false))
        ]

        if !filters.searchText.isEmpty { queryItems.append(URLQueryItem(name: "search_text", value: filters.searchText)) }
        if !filters.apiSearchKeyword.isEmpty { queryItems.append(URLQueryItem(name: "search_keyword", value: filters.apiSearchKeyword)) }
        if !filters.city.isEmpty { queryItems.append(URLQueryItem(name: "city", value: filters.city)) }
        if !filters.state.isEmpty { queryItems.append(URLQueryItem(name: "state", value: filters.state)) }

        if let priority = filters.priorityScore { queryItems.append(URLQueryItem(name: "priority_score", value: priority.rawValue)) }
        if let hasWebsite = filters.hasWebsite { queryItems.append(URLQueryItem(name: "has_website", value: String(hasWebsite))) }
        if let websiteType = filters.websiteType { queryItems.append(URLQueryItem(name: "website_type", value: websiteType.rawValue)) }
        if let contacted = filters.contacted { queryItems.append(URLQueryItem(name: "contacted", value: String(contacted))) }
        if !filters.searchId.isEmpty { queryItems.append(URLQueryItem(name: "search_id", value: filters.searchId)) }

        let response: PaginatedResponse<LeadDTO> = try await request(
            method: "GET",
            path: "leads",
            queryItems: queryItems
        )
        return response
    }

    func fetchAllLeads(filters: LeadFilters, pageSize: Int = APIConfiguration.defaultPageSize) async throws -> [LeadDTO] {
        var page = 1
        var all: [LeadDTO] = []
        while true {
            let pageResult = try await fetchLeads(filters: filters, page: page, pageSize: pageSize)
            all.append(contentsOf: pageResult.items)
            if !pageResult.hasNextPage { break }
            page += 1
        }
        return all
    }

    func fetchLead(id: String) async throws -> LeadDTO {
        try await request(method: "GET", path: "leads/\(id)")
    }

    func patchLead(id: String, patch: LeadPatch) async throws -> LeadDTO {
        try await request(method: "PATCH", path: "leads/\(id)", body: patch)
    }

    // MARK: - Call queue

    func probeCallSettings() async throws -> CallingSettingsDTO? {
        do {
            return try await fetchCallSettings()
        } catch APIError.notFound {
            return nil
        }
    }

    func fetchCallSettings() async throws -> CallingSettingsDTO {
        try await request(method: "GET", path: "call-settings")
    }

    func patchCallSettings(_ patch: CallingSettingsPatch) async throws -> CallingSettingsDTO {
        try await request(method: "PATCH", path: "call-settings", body: patch)
    }

    func fetchCallQueue(
        category: String,
        page: Int,
        pageSize: Int = APIConfiguration.defaultPageSize,
        overrideEarly: Bool
    ) async throws -> CallQueueResponseDTO {
        try await request(
            method: "GET",
            path: "call-queue",
            queryItems: [
                URLQueryItem(name: "category", value: category),
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "page_size", value: String(min(pageSize, 100))),
                URLQueryItem(name: "override_early", value: overrideEarly ? "true" : "false")
            ]
        )
    }

    func fetchAllCallQueue(category: String, overrideEarly: Bool) async throws -> [LeadDTO] {
        var page = 1
        var all: [LeadDTO] = []
        while true {
            let pageResult = try await fetchCallQueue(
                category: category,
                page: page,
                pageSize: APIConfiguration.defaultPageSize,
                overrideEarly: overrideEarly
            )
            all.append(contentsOf: pageResult.items)
            if !pageResult.hasNextPage { break }
            page += 1
        }
        return all
    }

    func recordCallOutcome(leadId: String, payload: CallOutcomeCreateRequest) async throws -> LeadDTO {
        try await request(method: "POST", path: "leads/\(leadId)/call-outcomes", body: payload)
    }

    func reactivateLead(id: String) async throws -> LeadDTO {
        try await request(method: "POST", path: "leads/\(id)/reactivate")
    }

    // MARK: - Usage

    func fetchPlacesUsage() async throws -> PlacesUsageDTO {
        try await request(method: "GET", path: "usage")
    }

    // MARK: - Searches

    func createSearch(_ payload: SearchCreateRequest) async throws -> SearchDTO {
        try await request(method: "POST", path: "searches", body: payload)
    }

    func fetchSearch(id: String) async throws -> SearchDTO {
        try await request(method: "GET", path: "searches/\(id)")
    }

    func waitForSearch(id: String) async throws -> SearchDTO {
        while true {
            let search = try await fetchSearch(id: id)
            if search.status == "completed" { return search }
            if search.status == "failed" {
                throw APIError.searchFailed(message: search.errorMessage ?? "Search failed")
            }
            try await Task.sleep(nanoseconds: UInt64(APIConfiguration.searchPollInterval * 1_000_000_000))
        }
    }

    func fetchSearchHistory(page: Int, pageSize: Int = APIConfiguration.defaultPageSize) async throws -> PaginatedResponse<SearchDTO> {
        try await request(
            method: "GET",
            path: "searches",
            queryItems: [
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "page_size", value: String(pageSize))
            ]
        )
    }

    func fetchAllSearches(pageSize: Int = APIConfiguration.defaultPageSize) async throws -> [SearchDTO] {
        var page = 1
        var all: [SearchDTO] = []
        while true {
            let pageResult = try await fetchSearchHistory(page: page, pageSize: pageSize)
            all.append(contentsOf: pageResult.items)
            if !pageResult.hasNextPage { break }
            page += 1
        }
        return all
    }

    // MARK: - Outreach actions

    func addOutreachAction(leadId: String, payload: OutreachActionCreateRequest) async throws -> LeadDTO {
        try await request(method: "POST", path: "leads/\(leadId)/outreach-actions", body: payload)
    }

    func updateOutreachAction(leadId: String, actionId: String, payload: OutreachActionUpdateRequest) async throws -> LeadDTO {
        try await request(method: "PATCH", path: "leads/\(leadId)/outreach-actions/\(actionId)", body: payload)
    }

    func deleteOutreachAction(leadId: String, actionId: String) async throws -> LeadDTO {
        try await request(method: "DELETE", path: "leads/\(leadId)/outreach-actions/\(actionId)")
    }
}

// Helper to encode arbitrary Encodable values.
private struct AnyEncodable: Encodable {
    private let _encode: (Encoder) throws -> Void

    init(_ wrapped: any Encodable) {
        _encode = { encoder in
            try wrapped.encode(to: encoder)
        }
    }

    func encode(to encoder: Encoder) throws {
        try _encode(encoder)
    }
}

