import Foundation

enum Priority: String, CaseIterable, Identifiable, Codable, Sendable {
    case high = "High"
    case medium = "Medium"
    case low = "Low"
    case unscored = "Unscored"

    var id: String { rawValue }

    var rank: Int {
        switch self {
        case .high: return 0
        case .medium: return 1
        case .low: return 2
        case .unscored: return 3
        }
    }

    var badgeVariant: BadgeVariant {
        switch self {
        case .high: return .danger
        case .medium: return .warning
        case .low: return .success
        case .unscored: return .neutral
        }
    }
}

struct Business: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var name: String
    var phone: String?
    var address: String?
    var websiteURL: String?
    var googleMapsURL: String?
    var searchKeyword: String?
    var searchId: String?
    var city: String?
    var state: String?
    var websiteAnalysis: WebsiteAnalysis?
    var websiteQualityScore: Int = 0
    var priorityScore: Priority = .unscored
    var manualPriority: Bool = false
    var notes: [String] = []
    var contacted: Bool = false
    var outreachStatus: OutreachStatus = .new
    var nextAction: NextAction?
    var followUpDate: Date?
    var outreachHistory: [OutreachAction] = []
    var archived: Bool = false
    var archivedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    var hasWebsite: Bool {
        websiteAnalysis?.hasWebsite ?? (websiteURL != nil)
    }

    var websiteType: WebsiteType {
        websiteAnalysis?.websiteType ?? .missing
    }

    var displayWebsite: String {
        websiteAnalysis?.finalURL ?? websiteURL ?? ""
    }

    func combinedNotes() -> String {
        let analysisNotes = websiteAnalysis?.notes ?? []
        var seen = Set<String>()
        var parts: [String] = []
        for note in notes + analysisNotes where !note.isEmpty {
            if seen.insert(note).inserted {
                parts.append(note)
            }
        }
        return parts.joined(separator: "; ")
    }

    var dedupeKey: String {
        let normalizedName = name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let phoneDigits = phone?.filter(\.isNumber) ?? ""
        if !phoneDigits.isEmpty {
            return "\(normalizedName)|phone:\(phoneDigits)"
        }
        return "\(normalizedName)|\(city ?? "")|\(state ?? "")"
    }

    mutating func recomputeContactStateFromHistory() {
        let hasContactAction = outreachHistory.contains {
            OutreachActionType.contactActions.contains($0.actionType)
        }
        contacted = hasContactAction
        if !hasContactAction, outreachStatus == .contacted {
            outreachStatus = .new
        }
    }
}
