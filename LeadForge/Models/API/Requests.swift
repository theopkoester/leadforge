import Foundation

struct SearchCreateRequest: Encodable {
    let keyword: String
    let city: String
    let state: String
    /// Sample-data searches may still send a count. Google searches omit this so the API returns every result Google provides.
    let limit: Int?
    let useSampleData: Bool

    private enum CodingKeys: String, CodingKey {
        case keyword, city, state, limit
        case useSampleData = "use_sample_data"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(keyword, forKey: .keyword)
        try container.encode(city, forKey: .city)
        try container.encode(state, forKey: .state)
        try container.encodeIfPresent(limit, forKey: .limit)
        try container.encode(useSampleData, forKey: .useSampleData)
    }
}

struct LeadPatch: Encodable {
    var notes: [String]?
    var outreachStatus: String?
    var contacted: Bool?
    var websiteQualityScore: Int?
    var priorityScore: String?
    var manualPriority: Bool?
    var nextAction: String?
    var followUpDate: Date?
    var archived: Bool?

    private enum CodingKeys: String, CodingKey {
        case notes
        case outreachStatus = "outreach_status"
        case contacted
        case websiteQualityScore = "website_quality_score"
        case priorityScore = "priority_score"
        case manualPriority = "manual_priority"
        case nextAction = "next_action"
        case followUpDate = "follow_up_date"
        case archived
    }
}

struct OutreachActionCreateRequest: Encodable {
    let actionType: String
    let notes: String
    let occurredAt: Date?
    let actionId: String?

    private enum CodingKeys: String, CodingKey {
        case actionType = "action_type"
        case notes
        case occurredAt = "occurred_at"
        case actionId = "action_id"
    }
}

struct OutreachActionUpdateRequest: Encodable {
    let actionType: String?
    let notes: String?
    let occurredAt: Date?

    private enum CodingKeys: String, CodingKey {
        case actionType = "action_type"
        case notes
        case occurredAt = "occurred_at"
    }
}

