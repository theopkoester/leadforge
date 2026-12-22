import Foundation

enum CallOutcome: String, CaseIterable, Identifiable, Hashable, Sendable {
    case noAnswer = "No Answer"
    case voicemail = "Left Voicemail"
    case notInterested = "Not Interested"
    case interested = "Interested"
    case requestedCallback = "Requested Callback"
    case wrongNumber = "Wrong Number"

    var id: String { rawValue }

    /// Dialer shortcut keys 1–6, matching the 2x3 outcome grid order.
    var shortcutNumber: Int {
        switch self {
        case .noAnswer: return 1
        case .voicemail: return 2
        case .notInterested: return 3
        case .interested: return 4
        case .requestedCallback: return 5
        case .wrongNumber: return 6
        }
    }

    var systemImage: String {
        switch self {
        case .noAnswer: return "phone.down"
        case .voicemail: return "recordingtape"
        case .notInterested: return "hand.thumbsdown"
        case .interested: return "hand.thumbsup"
        case .requestedCallback: return "phone.arrow.down.left"
        case .wrongNumber: return "exclamationmark.triangle"
        }
    }

    /// Maps onto an existing LeadFinder outreach `action_type`. Unknown types are rejected by the current API.
    var persistedActionType: OutreachActionType {
        switch self {
        case .voicemail:
            return .voicemail
        case .requestedCallback:
            return .followUpScheduled
        case .noAnswer, .notInterested, .interested, .wrongNumber:
            return .other
        }
    }

    /// Optional pipeline status written after a successful outreach save. Uses existing status values only.
    var resultingStatus: OutreachStatus? {
        switch self {
        case .interested: return .qualified
        case .notInterested: return .closedLost
        case .requestedCallback: return .followUpScheduled
        default: return nil
        }
    }

    var countsAsReached: Bool {
        switch self {
        case .interested, .notInterested, .requestedCallback:
            return true
        default:
            return false
        }
    }

    var isUnanswered: Bool {
        self == .noAnswer || self == .voicemail
    }

    var requiresFollowUpPrompt: Bool {
        self == .interested || self == .requestedCallback
    }

    func persistedNotes(extra: String) -> String {
        let trimmed = extra.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Outcome: \(rawValue)"
        }
        return "Outcome: \(rawValue). \(trimmed)"
    }

    static func parse(from action: OutreachAction) -> CallOutcome? {
        if action.actionType == .voicemail {
            return .voicemail
        }
        let notes = action.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefixes = ["Outcome: ", "outcome: "]
        var label = notes
        for prefix in prefixes where notes.hasPrefix(prefix) {
            label = String(notes.dropFirst(prefix.count))
            break
        }
        if let range = label.range(of: ". ") {
            label = String(label[..<range.lowerBound])
        }
        let normalized = label.trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.compare("Voicemail", options: .caseInsensitive) == .orderedSame {
            return .voicemail
        }
        return CallOutcome.allCases.first {
            $0.rawValue.compare(normalized, options: .caseInsensitive) == .orderedSame
        }
    }

    static func parse(lastOutcome raw: String?) -> CallOutcome? {
        guard let raw else { return nil }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.compare("Voicemail", options: .caseInsensitive) == .orderedSame {
            return .voicemail
        }
        return CallOutcome.allCases.first {
            $0.rawValue.compare(value, options: .caseInsensitive) == .orderedSame
        }
    }

    static let workspacePrimary: [CallOutcome] = [
        .noAnswer, .voicemail, .notInterested,
        .interested, .requestedCallback, .wrongNumber
    ]
    static let workspaceSecondary: [CallOutcome] = []
    static let dialerGrid: [CallOutcome] = workspacePrimary
}
