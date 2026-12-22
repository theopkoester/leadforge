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
    var phone: String?
    var email: String?
    var contactName: String?

    init(
        notes: [String]? = nil,
        outreachStatus: String? = nil,
        contacted: Bool? = nil,
        websiteQualityScore: Int? = nil,
        priorityScore: String? = nil,
        manualPriority: Bool? = nil,
        nextAction: String? = nil,
        followUpDate: Date? = nil,
        archived: Bool? = nil,
        phone: String? = nil,
        email: String? = nil,
        contactName: String? = nil
    ) {
        self.notes = notes
        self.outreachStatus = outreachStatus
        self.contacted = contacted
        self.websiteQualityScore = websiteQualityScore
        self.priorityScore = priorityScore
        self.manualPriority = manualPriority
        self.nextAction = nextAction
        self.followUpDate = followUpDate
        self.archived = archived
        self.phone = phone
        self.email = email
        self.contactName = contactName
    }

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
        case phone
        case email
        case contactName = "contact_name"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(notes, forKey: .notes)
        try container.encodeIfPresent(outreachStatus, forKey: .outreachStatus)
        try container.encodeIfPresent(contacted, forKey: .contacted)
        try container.encodeIfPresent(websiteQualityScore, forKey: .websiteQualityScore)
        try container.encodeIfPresent(priorityScore, forKey: .priorityScore)
        try container.encodeIfPresent(manualPriority, forKey: .manualPriority)
        try container.encodeIfPresent(nextAction, forKey: .nextAction)
        try container.encodeIfPresent(followUpDate, forKey: .followUpDate)
        try container.encodeIfPresent(archived, forKey: .archived)
        try container.encodeIfPresent(phone, forKey: .phone)
        try container.encodeIfPresent(email, forKey: .email)
        try container.encodeIfPresent(contactName, forKey: .contactName)
    }
}

struct CallOutcomeCreateRequest: Encodable {
    let outcome: String
    let outcomeId: String
    let notes: String
    let occurredAt: Date
    let email: String?
    let contactName: String?
    let callbackAt: Date?
    let cooldownHours: Int?

    private enum CodingKeys: String, CodingKey {
        case outcome
        case outcomeId = "outcome_id"
        case notes
        case occurredAt = "occurred_at"
        case email
        case contactName = "contact_name"
        case callbackAt = "callback_at"
        case cooldownHours = "cooldown_hours"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(outcome, forKey: .outcome)
        try container.encode(outcomeId, forKey: .outcomeId)
        try container.encode(notes, forKey: .notes)
        try container.encode(occurredAt, forKey: .occurredAt)
        try container.encodeIfPresent(email, forKey: .email)
        try container.encodeIfPresent(contactName, forKey: .contactName)
        try container.encodeIfPresent(callbackAt, forKey: .callbackAt)
        try container.encodeIfPresent(cooldownHours, forKey: .cooldownHours)
    }
}

struct CallingSettingsPatch: Encodable {
    var noAnswerCooldownHours: Int?
    var voicemailCooldownHours: Int?
    var maxUnansweredAttempts: Int?
    var includeMaxUnansweredAttempts: Bool

    private enum CodingKeys: String, CodingKey {
        case noAnswerCooldownHours = "no_answer_cooldown_hours"
        case voicemailCooldownHours = "voicemail_cooldown_hours"
        case maxUnansweredAttempts = "max_unanswered_attempts"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(noAnswerCooldownHours, forKey: .noAnswerCooldownHours)
        try container.encodeIfPresent(voicemailCooldownHours, forKey: .voicemailCooldownHours)
        if includeMaxUnansweredAttempts {
            try container.encode(maxUnansweredAttempts, forKey: .maxUnansweredAttempts)
        }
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

