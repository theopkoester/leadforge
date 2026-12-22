import Foundation

struct LeadFilters: Equatable, Sendable {
    var searchText: String = ""
    var searchKeyword: String = ""
    var city: String = ""
    var state: String = ""
    var priorityScore: Priority?
    var hasWebsite: Bool?
    var websiteType: WebsiteType?
    var contacted: Bool?
    var recentlyAdded: Bool = false
    var archived: Bool? = false
    var searchId: String = ""
}

enum LeadSortOption: String, CaseIterable, Identifiable, Sendable {
    case recommended
    case updatedDesc = "updated_desc"
    case updatedAsc = "updated_asc"
    case priority
    case scoreAsc = "score_asc"
    case scoreDesc = "score_desc"
    case notContacted = "not_contacted"
    case nameAsc = "name_asc"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .recommended: return "Recommended"
        case .updatedDesc: return "Newest Updated"
        case .updatedAsc: return "Oldest Updated"
        case .priority: return "Highest Priority"
        case .scoreAsc: return "Lowest Website Score"
        case .scoreDesc: return "Highest Website Score"
        case .notContacted: return "Not Contacted First"
        case .nameAsc: return "Business Name A-Z"
        }
    }
}

enum LeadFilterToken: String, Identifiable, CaseIterable, Hashable {
    case searchText
    case searchLocation
    case highPriority
    case noWebsite
    case facebookOnly
    case brokenWebsite
    case recentlyAdded
    case contacted
    case notContacted

    var id: String { rawValue }

    var label: String {
        switch self {
        case .searchText: return "Search"
        case .searchLocation: return "Location"
        case .highPriority: return "High Priority"
        case .noWebsite: return "No Website"
        case .facebookOnly: return "Facebook Only"
        case .brokenWebsite: return "Broken Site"
        case .recentlyAdded: return "Recently Added"
        case .contacted: return "Contacted"
        case .notContacted: return "Not Contacted"
        }
    }
}

extension LeadFilters {
    var activeInboxFilterTokens: [LeadFilterToken] {
        var tokens: [LeadFilterToken] = []
        if !searchText.isEmpty { tokens.append(.searchText) }
        if !searchKeyword.isEmpty || !city.isEmpty || !state.isEmpty {
            tokens.append(.searchLocation)
        }
        if priorityScore == .high { tokens.append(.highPriority) }
        if hasWebsite == false { tokens.append(.noWebsite) }
        if websiteType == .facebookOnly { tokens.append(.facebookOnly) }
        if websiteType == .broken { tokens.append(.brokenWebsite) }
        if recentlyAdded { tokens.append(.recentlyAdded) }
        if contacted == true { tokens.append(.contacted) }
        if contacted == false { tokens.append(.notContacted) }
        return tokens
    }

    func label(for token: LeadFilterToken) -> String {
        switch token {
        case .searchText:
            return searchText
        case .searchLocation:
            let keyword = searchKeyword.isEmpty ? nil : searchKeyword
            let location = [city, state].filter { !$0.isEmpty }.joined(separator: ", ")
            if let keyword, !location.isEmpty { return "\(keyword) · \(location)" }
            if let keyword { return keyword }
            if !location.isEmpty { return location }
            return token.label
        default:
            return token.label
        }
    }

    mutating func clear(_ token: LeadFilterToken) {
        switch token {
        case .searchText:
            searchText = ""
        case .searchLocation:
            searchKeyword = ""
            city = ""
            state = ""
        case .highPriority:
            priorityScore = nil
        case .noWebsite:
            hasWebsite = nil
        case .facebookOnly, .brokenWebsite:
            websiteType = nil
        case .recentlyAdded:
            recentlyAdded = false
        case .contacted, .notContacted:
            contacted = nil
        }
    }

    var hasActiveInboxFilters: Bool {
        !activeInboxFilterTokens.isEmpty
    }
}
