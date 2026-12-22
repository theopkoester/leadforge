import Foundation

enum WebsiteQualityBand: String, CaseIterable, Identifiable, Sendable {
    case any
    case weak
    case fair
    case strong

    var id: String { rawValue }

    var label: String {
        switch self {
        case .any: return "Any quality"
        case .weak: return "Weak (0–50)"
        case .fair: return "Fair (51–75)"
        case .strong: return "Strong (76–100)"
        }
    }

    func contains(_ score: Int) -> Bool {
        switch self {
        case .any: return true
        case .weak: return score <= 50
        case .fair: return (51...75).contains(score)
        case .strong: return score >= 76
        }
    }
}

struct LeadFilters: Equatable, Sendable {
    var searchText: String = ""
    var searchKeyword: String = ""
    var city: String = ""
    var state: String = ""
    var priorityScore: Priority?
    var hasWebsite: Bool?
    var websiteType: WebsiteType?
    var websiteQuality: WebsiteQualityBand = .any
    var contacted: Bool?
    var outreachStatus: OutreachStatus?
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
    case category
    case location
    case priority
    case websiteType
    case websiteQuality
    case contacted
    case pipeline
    case recentlyAdded

    var id: String { rawValue }

    var label: String {
        switch self {
        case .searchText: return "Name"
        case .category: return "Category"
        case .location: return "Location"
        case .priority: return "Priority"
        case .websiteType: return "Website"
        case .websiteQuality: return "Website Quality"
        case .contacted: return "Contact"
        case .pipeline: return "Pipeline"
        case .recentlyAdded: return "Recently Added"
        }
    }
}

extension LeadFilters {
    var activeInboxFilterTokens: [LeadFilterToken] {
        var tokens: [LeadFilterToken] = []
        if !searchText.isEmpty { tokens.append(.searchText) }
        if !searchKeyword.isEmpty { tokens.append(.category) }
        if !city.isEmpty || !state.isEmpty { tokens.append(.location) }
        if priorityScore != nil { tokens.append(.priority) }
        if websiteType != nil || hasWebsite != nil { tokens.append(.websiteType) }
        if websiteQuality != .any { tokens.append(.websiteQuality) }
        if contacted != nil { tokens.append(.contacted) }
        if outreachStatus != nil { tokens.append(.pipeline) }
        if recentlyAdded { tokens.append(.recentlyAdded) }
        return tokens
    }

    func label(for token: LeadFilterToken) -> String {
        switch token {
        case .searchText:
            return searchText
        case .category:
            return searchKeyword
        case .location:
            let location = [city, state].filter { !$0.isEmpty }.joined(separator: ", ")
            return location.isEmpty ? token.label : location
        case .priority:
            return priorityScore?.rawValue ?? token.label
        case .websiteType:
            if let websiteType { return websiteType.displayLabel }
            if hasWebsite == false { return "No Website" }
            if hasWebsite == true { return "Has Website" }
            return token.label
        case .websiteQuality:
            return websiteQuality.label
        case .contacted:
            if contacted == true { return "Contacted" }
            if contacted == false { return "Not Contacted" }
            return token.label
        case .pipeline:
            return outreachStatus?.rawValue ?? token.label
        case .recentlyAdded:
            return token.label
        }
    }

    mutating func clear(_ token: LeadFilterToken) {
        switch token {
        case .searchText:
            searchText = ""
        case .category:
            searchKeyword = ""
        case .location:
            city = ""
            state = ""
        case .priority:
            priorityScore = nil
        case .websiteType:
            websiteType = nil
            hasWebsite = nil
        case .websiteQuality:
            websiteQuality = .any
        case .contacted:
            contacted = nil
        case .pipeline:
            outreachStatus = nil
        case .recentlyAdded:
            recentlyAdded = false
        }
    }

    var hasActiveInboxFilters: Bool {
        !activeInboxFilterTokens.isEmpty
    }
}
