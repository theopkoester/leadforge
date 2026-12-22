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
    var email: String?
    var contactName: String?
    var lastAttemptAt: Date?
    var lastOutcomeRaw: String?
    var lastOutcomeAt: Date?
    var attemptCount: Int?
    var unansweredAttemptCount: Int?
    var nextEligibleCallAt: Date?
    var phoneValid: Bool?
    var phoneInvalidReason: String?
    var automaticCallingEligible: Bool?
    var requiresReview: Bool?
    var callbackPending: Bool?
    var callingEligibilityRaw: String?
    var queueCategoryRaw: String?
    var callQueueCategories: [String] = []
    var callOutcomeIDs: [String] = []
    var serverCallContractPresent: Bool = false
    var serverNextEligiblePresent: Bool = false
    var serverQueueCategoriesPresent: Bool = false

    var hasWebsite: Bool {
        websiteAnalysis?.hasWebsite ?? (websiteURL != nil)
    }

    var websiteType: WebsiteType {
        websiteAnalysis?.websiteType ?? .missing
    }

    var displayWebsite: String {
        websiteAnalysis?.finalURL ?? websiteURL ?? ""
    }

    func storedNoteItems() -> [String] {
        notes.flatMap { note in
            note.split(separator: ";").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        }
        .filter { !$0.isEmpty }
    }

    func conversationNoteItems() -> [String] {
        storedNoteItems().filter { !isAuditNote($0) }
    }

    func auditNoteItems() -> [String] {
        let analysisNotes = (websiteAnalysis?.notes ?? []).flatMap { note in
            note.split(separator: ";").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        }
        var seen = Set<String>()
        var items: [String] = []
        for note in storedNoteItems() + analysisNotes {
            guard !note.isEmpty, isAuditNote(note) || analysisNotes.contains(note) else { continue }
            if seen.insert(note).inserted {
                items.append(note)
            }
        }
        return items
    }

    func conversationNotes() -> String {
        conversationNoteItems().joined(separator: "; ")
    }

    func notesBySavingConversation(_ conversation: String) -> String {
        let edited = conversation
            .split(separator: ";")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !isAuditNote($0) }
        let preserved = storedNoteItems().filter { isAuditNote($0) }
        var seen = Set<String>()
        return (edited + preserved).filter { seen.insert($0).inserted }.joined(separator: "; ")
    }

    private func isAuditNote(_ note: String) -> Bool {
        let value = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let scoringPrefixes = [
            "Highest priority:",
            "High priority:",
            "Medium priority:",
            "Low priority:"
        ]
        if scoringPrefixes.contains(where: { value.hasPrefix($0) }) {
            return true
        }
        let analysisNotes = (websiteAnalysis?.notes ?? []).map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if analysisNotes.contains(value) {
            return true
        }
        let auditPhrases = [
            "No website listed on Google profile",
            "Google profile points to Facebook",
            "Google profile points to a social/profile page",
            "Mobile friendliness",
            "Contact page link found",
            "Contact form heuristic",
            "no contact form detected",
            "No contact form detected",
            "No SSL",
            "does not appear to support HTTPS",
            "viewport meta tag",
            "Website appears broken",
            "Website returned HTTP",
            "Website returned non-HTML",
            "SSL error for",
            "Request failed for"
        ]
        return auditPhrases.contains { value.localizedCaseInsensitiveContains($0) }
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
