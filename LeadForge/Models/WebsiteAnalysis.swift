import Foundation

enum WebsiteType: String, Codable, CaseIterable, Sendable {
    case missing
    case facebookOnly = "facebook-only"
    case socialOnly = "social-only"
    case broken
    case missingSSL = "missing-ssl"
    case unverified
    case businessWebsite = "business-website"

    var displayLabel: String {
        switch self {
        case .missing: return "No Website"
        case .facebookOnly: return "Facebook Only"
        case .socialOnly: return "Social Only"
        case .broken: return "Broken Site"
        case .missingSSL: return "No SSL"
        case .unverified: return "Unverified"
        case .businessWebsite: return "Website Live"
        }
    }

    var badgeVariant: BadgeVariant {
        switch self {
        case .missing, .facebookOnly, .socialOnly, .broken:
            return .danger
        case .missingSSL, .unverified:
            return .warning
        case .businessWebsite:
            return .success
        }
    }

    static func parse(_ raw: String) -> WebsiteType? {
        WebsiteType(rawValue: raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
    }
}

struct WebsiteAnalysis: Codable, Hashable, Sendable {
    var url: String?
    var hasWebsite: Bool = false
    var websiteType: WebsiteType = .missing
    var isFacebookOnly: Bool = false
    var isBroken: Bool = false
    var hasSSL: Bool = false
    var isMobileFriendly: Bool?
    var hasContactForm: Bool = false
    var statusCode: Int?
    var finalURL: String?
    var pageTitle: String?
    var loadError: String?
    var notes: [String] = []
}
