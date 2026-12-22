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
    var selectedCategories: Set<String> = []
    var city: String = ""
    var state: String = ""
    var priorityScores: Set<Priority> = []
    var hasWebsite: Bool?
    var websiteTypes: Set<WebsiteType> = []
    var websiteQualities: Set<WebsiteQualityBand> = []
    var contactedValues: Set<Bool> = []
    var outreachStatuses: Set<OutreachStatus> = []
    var recentlyAdded: Bool = false
    var archived: Bool? = false
    var searchId: String = ""

    var priorityScore: Priority? {
        get { priorityScores.count == 1 ? priorityScores.first : nil }
        set { priorityScores = newValue.map { [$0] } ?? [] }
    }

    var websiteType: WebsiteType? {
        get { websiteTypes.count == 1 ? websiteTypes.first : nil }
        set { websiteTypes = newValue.map { [$0] } ?? [] }
    }

    var websiteQuality: WebsiteQualityBand {
        get { websiteQualities.count == 1 ? (websiteQualities.first ?? .any) : .any }
        set { websiteQualities = newValue == .any ? [] : [newValue] }
    }

    var contacted: Bool? {
        get { contactedValues.count == 1 ? contactedValues.first : nil }
        set { contactedValues = newValue.map { [$0] } ?? [] }
    }

    var outreachStatus: OutreachStatus? {
        get { outreachStatuses.count == 1 ? outreachStatuses.first : nil }
        set { outreachStatuses = newValue.map { [$0] } ?? [] }
    }

    var apiSearchKeyword: String {
        if !searchKeyword.isEmpty { return searchKeyword }
        return selectedCategories.count == 1 ? (selectedCategories.first ?? "") : ""
    }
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
        if !searchKeyword.isEmpty || !selectedCategories.isEmpty { tokens.append(.category) }
        if !city.isEmpty || !state.isEmpty { tokens.append(.location) }
        if !priorityScores.isEmpty { tokens.append(.priority) }
        if !websiteTypes.isEmpty || hasWebsite != nil { tokens.append(.websiteType) }
        if !websiteQualities.isEmpty { tokens.append(.websiteQuality) }
        if !contactedValues.isEmpty { tokens.append(.contacted) }
        if !outreachStatuses.isEmpty { tokens.append(.pipeline) }
        if recentlyAdded { tokens.append(.recentlyAdded) }
        return tokens
    }

    func label(for token: LeadFilterToken) -> String {
        switch token {
        case .searchText:
            return searchText
        case .category:
            let selected = selectedCategories.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            let labels = ([searchKeyword].filter { !$0.isEmpty } + selected)
            return labels.isEmpty ? token.label : labels.joined(separator: ", ")
        case .location:
            let location = [city, state].filter { !$0.isEmpty }.joined(separator: ", ")
            return location.isEmpty ? token.label : location
        case .priority:
            let labels = Priority.allCases.filter { priorityScores.contains($0) }.map(\.rawValue)
            return labels.isEmpty ? token.label : labels.joined(separator: ", ")
        case .websiteType:
            let labels = WebsiteType.allCases.filter { websiteTypes.contains($0) }.map(\.displayLabel)
            if !labels.isEmpty { return labels.joined(separator: ", ") }
            if hasWebsite == false { return "No Website" }
            if hasWebsite == true { return "Has Website" }
            return token.label
        case .websiteQuality:
            let labels = WebsiteQualityBand.allCases.filter { $0 != .any && websiteQualities.contains($0) }.map(\.label)
            return labels.isEmpty ? token.label : labels.joined(separator: ", ")
        case .contacted:
            var labels: [String] = []
            if contactedValues.contains(true) { labels.append("Contacted") }
            if contactedValues.contains(false) { labels.append("Not Contacted") }
            return labels.isEmpty ? token.label : labels.joined(separator: ", ")
        case .pipeline:
            let labels = OutreachStatus.allCases.filter { outreachStatuses.contains($0) }.map(\.rawValue)
            return labels.isEmpty ? token.label : labels.joined(separator: ", ")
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
            selectedCategories = []
        case .location:
            city = ""
            state = ""
        case .priority:
            priorityScores = []
        case .websiteType:
            websiteTypes = []
            hasWebsite = nil
        case .websiteQuality:
            websiteQualities = []
        case .contacted:
            contactedValues = []
        case .pipeline:
            outreachStatuses = []
        case .recentlyAdded:
            recentlyAdded = false
        }
    }

    var hasActiveInboxFilters: Bool {
        !activeInboxFilterTokens.isEmpty
    }
}
