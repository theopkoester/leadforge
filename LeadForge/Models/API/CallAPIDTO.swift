import Foundation

struct CallingSettingsDTO: Decodable, Equatable {
    let noAnswerCooldownHours: Int
    let voicemailCooldownHours: Int
    let maxUnansweredAttempts: Int?

    private enum CodingKeys: String, CodingKey {
        case noAnswerCooldownHours = "no_answer_cooldown_hours"
        case voicemailCooldownHours = "voicemail_cooldown_hours"
        case maxUnansweredAttempts = "max_unanswered_attempts"
    }
}

struct CallQueueResponseDTO: Decodable {
    let items: [LeadDTO]
    let total: Int
    let page: Int
    let pageSize: Int
    let hasNextPage: Bool
    let category: String
    let overrideEarly: Bool

    private enum CodingKeys: String, CodingKey {
        case items, total, page, category
        case pageSize = "page_size"
        case hasNextPage = "has_next_page"
        case overrideEarly = "override_early"
    }
}
