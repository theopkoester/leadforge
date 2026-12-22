import Foundation
import SwiftUI

enum OutreachActionType: String, CaseIterable, Identifiable, Codable, Sendable {
    case called = "Called"
    case emailed = "Emailed"
    case voicemail = "Voicemail"
    case text = "Text"
    case followUpScheduled = "Follow-Up Scheduled"
    case meeting = "Meeting"
    case other = "Other"

    var id: String { rawValue }

    static let contactActions: Set<OutreachActionType> = [.called, .emailed, .meeting, .text, .voicemail]

    static let quickLogActions: [OutreachActionType] = [.called, .emailed, .text, .voicemail, .meeting, .followUpScheduled, .other]

    var systemImage: String {
        switch self {
        case .called: return "phone.fill"
        case .emailed: return "envelope.fill"
        case .voicemail: return "recordingtape"
        case .text: return "message.fill"
        case .followUpScheduled: return "calendar.badge.clock"
        case .meeting: return "person.2.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .called: return Color(red: 0.220, green: 0.741, blue: 0.973)
        case .emailed: return Color(red: 0.655, green: 0.545, blue: 0.980)
        case .voicemail: return Color(red: 0.984, green: 0.573, blue: 0.235)
        case .text: return Color(red: 0.133, green: 0.773, blue: 0.369)
        case .followUpScheduled: return Color(red: 0.984, green: 0.749, blue: 0.141)
        case .meeting: return Color(red: 0.925, green: 0.282, blue: 0.600)
        case .other: return LeadForgeTheme.mutedText
        }
    }
}

enum OutreachStatus: String, CaseIterable, Identifiable, Codable, Sendable {
    case new = "New"
    case qualified = "Qualified"
    case contacted = "Contacted"
    case followUpScheduled = "Follow-Up Scheduled"
    case closedWon = "Closed Won"
    case closedLost = "Closed Lost"

    var id: String { rawValue }

    var badgeVariant: BadgeVariant {
        switch self {
        case .contacted, .closedWon:
            return .success
        case .followUpScheduled, .qualified:
            return .warning
        case .new, .closedLost:
            return .neutral
        }
    }
}

enum NextAction: String, CaseIterable, Identifiable, Codable, Sendable {
    case callDecisionMaker = "Call decision maker"
    case sendWebsiteAudit = "Send website audit"
    case emailIntro = "Email intro"
    case followUp = "Follow up"
    case prepareProposal = "Prepare proposal"

    var id: String { rawValue }
}

struct OutreachAction: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    /// Stable API `action_id` used for PATCH/DELETE outreach endpoints.
    var apiActionId: String = ""
    var actionType: OutreachActionType
    var notes: String = ""
    var occurredAt: Date = Date()

    enum CodingKeys: String, CodingKey {
        case id, apiActionId, actionType, notes, occurredAt
    }

    init(
        id: UUID = UUID(),
        apiActionId: String = "",
        actionType: OutreachActionType,
        notes: String = "",
        occurredAt: Date = Date()
    ) {
        self.id = id
        self.apiActionId = apiActionId
        self.actionType = actionType
        self.notes = notes
        self.occurredAt = occurredAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        apiActionId = try container.decodeIfPresent(String.self, forKey: .apiActionId) ?? ""
        let typeRaw = try container.decode(String.self, forKey: .actionType)
        if let mapped = OutreachActionType(rawValue: typeRaw) {
            actionType = mapped
        } else if typeRaw.compare("No Answer", options: .caseInsensitive) == .orderedSame
                    || typeRaw.compare("Left Voicemail", options: .caseInsensitive) == .orderedSame
                    || typeRaw.compare("Not Interested", options: .caseInsensitive) == .orderedSame
                    || typeRaw.compare("Interested", options: .caseInsensitive) == .orderedSame
                    || typeRaw.compare("Requested Callback", options: .caseInsensitive) == .orderedSame
                    || typeRaw.compare("Wrong Number", options: .caseInsensitive) == .orderedSame {
            actionType = typeRaw.compare("Left Voicemail", options: .caseInsensitive) == .orderedSame ? .voicemail : .other
        } else {
            actionType = .other
        }
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        occurredAt = try container.decodeIfPresent(Date.self, forKey: .occurredAt) ?? Date()
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(apiActionId, forKey: .apiActionId)
        try container.encode(actionType.rawValue, forKey: .actionType)
        try container.encode(notes, forKey: .notes)
        try container.encode(occurredAt, forKey: .occurredAt)
    }
}
