import Foundation

struct WebsiteAnalysisDTO: Decodable {
    let url: String?
    let hasWebsite: Bool
    let websiteType: String
    let isFacebookOnly: Bool
    let isBroken: Bool
    let hasSSL: Bool
    let isMobileFriendly: Bool?
    let hasContactForm: Bool
    let statusCode: Int?
    let finalURL: String?
    let pageTitle: String?
    let loadError: String?
    let notes: [String]

    private enum CodingKeys: String, CodingKey {
        case url
        case hasWebsite = "has_website"
        case websiteType = "website_type"
        case isFacebookOnly = "is_facebook_only"
        case isBroken = "is_broken"
        case hasSSL = "has_ssl"
        case isMobileFriendly = "is_mobile_friendly"
        case hasContactForm = "has_contact_form"
        case statusCode = "status_code"
        case finalURL = "final_url"
        case pageTitle = "page_title"
        case loadError = "load_error"
        case notes
    }
}

struct OutreachActionDTO: Decodable {
    let actionId: String?
    let actionType: String
    let notes: String
    let occurredAt: Date?

    private enum CodingKeys: String, CodingKey {
        case actionId = "action_id"
        case actionType = "action_type"
        case notes
        case occurredAt = "occurred_at"
    }
}

struct CallOutcomeRecordDTO: Decodable {
    let outcomeId: String
    let outcome: String
    let occurredAt: Date?
    let notes: String
    let email: String?
    let contactName: String?
    let callbackAt: Date?
    let cooldownHours: Int?
    let nextEligibleCallAt: Date?

    private enum CodingKeys: String, CodingKey {
        case outcomeId = "outcome_id"
        case outcome
        case occurredAt = "occurred_at"
        case notes
        case email
        case contactName = "contact_name"
        case callbackAt = "callback_at"
        case cooldownHours = "cooldown_hours"
        case nextEligibleCallAt = "next_eligible_call_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        outcomeId = try container.decodeIfPresent(String.self, forKey: .outcomeId) ?? ""
        outcome = try container.decodeIfPresent(String.self, forKey: .outcome) ?? ""
        occurredAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .occurredAt)
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        email = try container.decodeIfPresent(String.self, forKey: .email)
        contactName = try container.decodeIfPresent(String.self, forKey: .contactName)
        callbackAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .callbackAt)
        cooldownHours = try container.decodeIfPresent(Int.self, forKey: .cooldownHours)
        nextEligibleCallAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .nextEligibleCallAt)
    }
}

struct LeadDTO: Decodable {
    let id: String
    let businessName: String
    let phone: String?
    let address: String?
    let website: String?
    let hasWebsite: Bool
    let websiteType: String
    let websiteQualityScore: Int
    let priorityScore: String
    let manualPriority: Bool
    let notes: [String]
    let googleMapsURL: String?
    let searchKeyword: String?
    let city: String?
    let state: String?
    let searchId: String?
    let websiteAnalysis: WebsiteAnalysisDTO?
    let contacted: Bool
    let outreachStatus: String
    let nextAction: String?
    let followUpDate: Date?
    let outreachHistory: [OutreachActionDTO]
    let archived: Bool
    let archivedAt: Date?
    let createdAt: Date
    let updatedAt: Date
    let email: String?
    let contactName: String?
    let lastCallAttemptAt: Date?
    let lastCallOutcome: String?
    let lastCallOutcomeAt: Date?
    let callAttemptCount: Int?
    let consecutiveUnansweredAttempts: Int?
    let nextEligibleCallAt: Date?
    let phoneValid: Bool?
    let phoneInvalidReason: String?
    let automaticCallingEligible: Bool?
    let requiresReview: Bool?
    let callbackPending: Bool?
    let callQueueCategories: [String]
    let callQueueCategory: String?
    let callOutcomes: [CallOutcomeRecordDTO]
    let hasCallQueueContract: Bool
    let hasNextEligibleCallAtKey: Bool
    let hasCallQueueCategoriesKey: Bool

    var resolvedEmail: String? {
        let value = email?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? nil : value
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case businessName = "business_name"
        case phone
        case address
        case website
        case hasWebsite = "has_website"
        case websiteType = "website_type"
        case websiteQualityScore = "website_quality_score"
        case priorityScore = "priority_score"
        case manualPriority = "manual_priority"
        case notes
        case googleMapsURL = "google_maps_url"
        case searchKeyword = "search_keyword"
        case city
        case state
        case searchId = "search_id"
        case websiteAnalysis = "website_analysis"
        case contacted
        case outreachStatus = "outreach_status"
        case nextAction = "next_action"
        case followUpDate = "follow_up_date"
        case outreachHistory = "outreach_history"
        case archived
        case archivedAt = "archived_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case email
        case contactName = "contact_name"
        case lastCallAttemptAt = "last_call_attempt_at"
        case lastCallOutcome = "last_call_outcome"
        case lastCallOutcomeAt = "last_call_outcome_at"
        case callAttemptCount = "call_attempt_count"
        case consecutiveUnansweredAttempts = "consecutive_unanswered_attempts"
        case nextEligibleCallAt = "next_eligible_call_at"
        case phoneValid = "phone_valid"
        case phoneInvalidReason = "phone_invalid_reason"
        case automaticCallingEligible = "automatic_calling_eligible"
        case requiresReview = "requires_review"
        case callbackPending = "callback_pending"
        case callQueueCategories = "call_queue_categories"
        case callQueueCategory = "call_queue_category"
        case callOutcomes = "call_outcomes"
    }

    private static let contractKeys: [CodingKeys] = [
        .lastCallAttemptAt,
        .lastCallOutcome,
        .lastCallOutcomeAt,
        .callAttemptCount,
        .consecutiveUnansweredAttempts,
        .nextEligibleCallAt,
        .phoneValid,
        .phoneInvalidReason,
        .automaticCallingEligible,
        .requiresReview,
        .callbackPending,
        .callQueueCategories,
        .callOutcomes
    ]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        businessName = try container.decode(String.self, forKey: .businessName)
        phone = try container.decodeIfPresent(String.self, forKey: .phone)
        address = try container.decodeIfPresent(String.self, forKey: .address)
        website = try container.decodeIfPresent(String.self, forKey: .website)
        hasWebsite = try container.decode(Bool.self, forKey: .hasWebsite)
        websiteType = try container.decode(String.self, forKey: .websiteType)
        websiteQualityScore = try container.decode(Int.self, forKey: .websiteQualityScore)
        priorityScore = try container.decode(String.self, forKey: .priorityScore)
        manualPriority = try container.decode(Bool.self, forKey: .manualPriority)
        notes = try container.decodeIfPresent([String].self, forKey: .notes) ?? []
        googleMapsURL = try container.decodeIfPresent(String.self, forKey: .googleMapsURL)
        searchKeyword = try container.decodeIfPresent(String.self, forKey: .searchKeyword)
        city = try container.decodeIfPresent(String.self, forKey: .city)
        state = try container.decodeIfPresent(String.self, forKey: .state)
        searchId = try container.decodeIfPresent(String.self, forKey: .searchId)
        websiteAnalysis = try container.decodeIfPresent(WebsiteAnalysisDTO.self, forKey: .websiteAnalysis)
        contacted = try container.decode(Bool.self, forKey: .contacted)
        outreachStatus = try container.decode(String.self, forKey: .outreachStatus)
        nextAction = try container.decodeIfPresent(String.self, forKey: .nextAction)
        followUpDate = try APIDateDecoding.decodeOptionalDate(container, forKey: .followUpDate)
        outreachHistory = try container.decodeIfPresent([OutreachActionDTO].self, forKey: .outreachHistory) ?? []
        archived = try container.decode(Bool.self, forKey: .archived)
        archivedAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .archivedAt)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        email = try container.decodeIfPresent(String.self, forKey: .email)
        contactName = try container.decodeIfPresent(String.self, forKey: .contactName)
        lastCallAttemptAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .lastCallAttemptAt)
        lastCallOutcome = try container.decodeIfPresent(String.self, forKey: .lastCallOutcome)
        lastCallOutcomeAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .lastCallOutcomeAt)
        callAttemptCount = try container.decodeIfPresent(Int.self, forKey: .callAttemptCount)
        consecutiveUnansweredAttempts = try container.decodeIfPresent(Int.self, forKey: .consecutiveUnansweredAttempts)
        nextEligibleCallAt = try APIDateDecoding.decodeOptionalDate(container, forKey: .nextEligibleCallAt)
        phoneValid = try container.decodeIfPresent(Bool.self, forKey: .phoneValid)
        phoneInvalidReason = try container.decodeIfPresent(String.self, forKey: .phoneInvalidReason)
        automaticCallingEligible = try container.decodeIfPresent(Bool.self, forKey: .automaticCallingEligible)
        requiresReview = try container.decodeIfPresent(Bool.self, forKey: .requiresReview)
        callbackPending = try container.decodeIfPresent(Bool.self, forKey: .callbackPending)
        callQueueCategories = try container.decodeIfPresent([String].self, forKey: .callQueueCategories) ?? []
        callQueueCategory = try container.decodeIfPresent(String.self, forKey: .callQueueCategory)
        callOutcomes = try container.decodeIfPresent([CallOutcomeRecordDTO].self, forKey: .callOutcomes) ?? []
        hasCallQueueContract = Self.contractKeys.contains { container.contains($0) }
        hasNextEligibleCallAtKey = container.contains(.nextEligibleCallAt)
        hasCallQueueCategoriesKey = container.contains(.callQueueCategories) || container.contains(.callQueueCategory)
    }
}
