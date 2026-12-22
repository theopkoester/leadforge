import Foundation

enum CallQueueCategory: String, CaseIterable, Identifiable, Sendable {
    case readyToCall = "Ready to Call"
    case neverContacted = "Never Contacted"
    case eligibleForRetry = "Eligible for Retry"
    case coolingDown = "Cooling Down"
    case scheduledCallbacks = "Scheduled Callbacks"
    case requiresReview = "Requires Review"

    var id: String { rawValue }
}

enum QueuePriorityMode: String, CaseIterable, Identifiable, Sendable {
    case newLeadsFirst = "New leads first"
    case retriesFirst = "Retries first"

    var id: String { rawValue }
}

struct CallQueueSettings: Equatable, Sendable {
    var noAnswerHours: Int
    var voicemailHours: Int
    var maxUnansweredAttempts: Int?
    var priorityMode: QueuePriorityMode
    var automaticAdvancement: Bool

    static let `default` = CallQueueSettings(
        noAnswerHours: 24,
        voicemailHours: 72,
        maxUnansweredAttempts: nil,
        priorityMode: .newLeadsFirst,
        automaticAdvancement: true
    )

    private enum DefaultsKey {
        static let noAnswerHours = "callQueue.noAnswerHours"
        static let voicemailHours = "callQueue.voicemailHours"
        static let maxUnansweredAttempts = "callQueue.maxUnansweredAttempts"
        static let priorityMode = "callQueue.priorityMode"
        static let automaticAdvancement = "callQueue.automaticAdvancement"
    }

    static func load() -> CallQueueSettings {
        let defaults = UserDefaults.standard
        var settings = CallQueueSettings.default
        let noAnswer = defaults.integer(forKey: DefaultsKey.noAnswerHours)
        if noAnswer > 0 { settings.noAnswerHours = noAnswer }
        let voicemail = defaults.integer(forKey: DefaultsKey.voicemailHours)
        if voicemail > 0 { settings.voicemailHours = voicemail }
        if defaults.object(forKey: DefaultsKey.maxUnansweredAttempts) != nil {
            let maxAttempts = defaults.integer(forKey: DefaultsKey.maxUnansweredAttempts)
            settings.maxUnansweredAttempts = maxAttempts > 0 ? maxAttempts : nil
        }
        if let raw = defaults.string(forKey: DefaultsKey.priorityMode),
           let mode = QueuePriorityMode(rawValue: raw) {
            settings.priorityMode = mode
        }
        if defaults.object(forKey: DefaultsKey.automaticAdvancement) != nil {
            settings.automaticAdvancement = defaults.bool(forKey: DefaultsKey.automaticAdvancement)
        }
        return settings
    }

    func save() {
        let defaults = UserDefaults.standard
        defaults.set(noAnswerHours, forKey: DefaultsKey.noAnswerHours)
        defaults.set(voicemailHours, forKey: DefaultsKey.voicemailHours)
        if let maxUnansweredAttempts {
            defaults.set(maxUnansweredAttempts, forKey: DefaultsKey.maxUnansweredAttempts)
        } else {
            defaults.removeObject(forKey: DefaultsKey.maxUnansweredAttempts)
        }
        defaults.set(priorityMode.rawValue, forKey: DefaultsKey.priorityMode)
        defaults.set(automaticAdvancement, forKey: DefaultsKey.automaticAdvancement)
    }
}

struct CallEligibility: Equatable, Sendable {
    var lastAttemptAt: Date?
    var lastOutcome: CallOutcome?
    var attemptCount: Int
    var unansweredAttemptCount: Int
    var nextEligibleCallAt: Date?
    var phoneValid: Bool
    var isCallableNow: Bool
    var category: CallQueueCategory?
    var exclusionReason: String?
    var usesServerContract: Bool
}

struct PendingOutcomeFollowUp: Identifiable, Equatable {
    enum Kind: Equatable {
        case interestedPreview
        case requestedCallback
    }

    var id: String { leadID + kindIdentifier }
    var leadID: String
    var kind: Kind
    var outreachAlreadySaved: Bool
    var reminderFailed: Bool = false
    var outcomeID: String? = nil
    var extraNotes: String = ""
    var occurredAt: Date = Date()

    private var kindIdentifier: String {
        switch kind {
        case .interestedPreview: return "-interested"
        case .requestedCallback: return "-callback"
        }
    }
}

enum LeadDeepLink {
    static let scheme = "leadforge"

    static func url(for leadID: String) -> URL {
        URL(string: "\(scheme)://lead/\(leadID)")!
    }

    static func leadID(from url: URL) -> String? {
        guard url.scheme == scheme else { return nil }
        if url.host == "lead" {
            let id = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            return id.isEmpty ? nil : id
        }
        let parts = url.path.split(separator: "/").map(String.init)
        if parts.first == "lead", parts.count >= 2 {
            return parts[1]
        }
        return nil
    }
}

enum PreviewReminderStore {
    private static let key = "callQueue.previewReminderIDs"

    static func reminderID(for leadID: String) -> String? {
        dictionary()[leadID]
    }

    static func setReminderID(_ reminderID: String, for leadID: String) {
        var values = dictionary()
        values[leadID] = reminderID
        UserDefaults.standard.set(values, forKey: key)
    }

    static func clear(for leadID: String) {
        var values = dictionary()
        values.removeValue(forKey: leadID)
        UserDefaults.standard.set(values, forKey: key)
    }

    private static func dictionary() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
    }
}
