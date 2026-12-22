import Foundation

enum SearchStatus: String, CaseIterable, Codable, Hashable, Sendable {
    case queued
    case running
    case completed
    case failed
}

struct SearchHistoryEntry: Identifiable, Hashable, Sendable {
    var id: String = UUID().uuidString
    var keyword: String
    var city: String
    var state: String
    var limit: Int
    var resultCount: Int
    var useSampleData: Bool
    var searchedAt: Date

    var status: SearchStatus = .completed
    var errorMessage: String?

    var locationLabel: String {
        [city, state].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var buttonTitle: String {
        let location = locationLabel.isEmpty ? "Unknown location" : locationLabel
        return "\(keyword.isEmpty ? "Search" : keyword)\n\(location)"
    }
}

struct PendingSearchEntry: Identifiable, Sendable {
    var id: String = UUID().uuidString
    var keyword: String
    var city: String
    var state: String
    var limit: Int
    var useSampleData: Bool

    var buttonTitle: String {
        let location = [city, state].filter { !$0.isEmpty }.joined(separator: ", ")
        return "\(keyword.isEmpty ? "Search" : keyword)\n\(location.isEmpty ? "Unknown location" : location) - Searching..."
    }
}

struct QueuedLeadSearch: Equatable, Sendable {
    var keyword: String
    var city: String
    var state: String
}

struct SearchFormState: Equatable, Sendable {
    var keyword: String = "roofing"
    var city: String = "Lakeland"
    var state: String = "FL"
    var limit: Int = 60
    var useSampleData: Bool = false
}
