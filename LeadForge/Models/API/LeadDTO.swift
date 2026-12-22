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
    }
}

