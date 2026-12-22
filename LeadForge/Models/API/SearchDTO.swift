import Foundation

struct PlacesUsageDTO: Decodable {
    let month: String
    let requestCount: Int
    let limit: Int
    let remaining: Int

    private enum CodingKeys: String, CodingKey {
        case month
        case requestCount = "request_count"
        case limit
        case remaining
    }
}

struct PlacesUsage: Equatable, Sendable {
    var month: String
    var requestCount: Int
    var limit: Int
    var remaining: Int

    init(dto: PlacesUsageDTO) {
        month = dto.month
        requestCount = dto.requestCount
        limit = dto.limit
        remaining = dto.remaining
    }
}

struct SearchDTO: Decodable {
    let id: String
    let status: String
    let keyword: String
    let city: String
    let state: String
    let limit: Int
    let useSampleData: Bool
    let resultCount: Int
    let errorMessage: String?
    let createdAt: Date?
    let startedAt: Date?
    let completedAt: Date?
    let updatedAt: Date?

    private enum CodingKeys: String, CodingKey {
        case id
        case status
        case keyword
        case city
        case state
        case limit
        case useSampleData = "use_sample_data"
        case resultCount = "result_count"
        case errorMessage = "error_message"
        case createdAt = "created_at"
        case startedAt = "started_at"
        case completedAt = "completed_at"
        case updatedAt = "updated_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        status = try container.decode(String.self, forKey: .status)
        keyword = try container.decode(String.self, forKey: .keyword)
        city = try container.decode(String.self, forKey: .city)
        state = try container.decode(String.self, forKey: .state)
        limit = try container.decode(Int.self, forKey: .limit)
        useSampleData = try container.decode(Bool.self, forKey: .useSampleData)
        resultCount = try container.decode(Int.self, forKey: .resultCount)
        errorMessage = try container.decodeIfPresent(String.self, forKey: .errorMessage)
        createdAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .createdAt)
        startedAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .startedAt)
        completedAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .completedAt)
        updatedAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .updatedAt)
    }
}
