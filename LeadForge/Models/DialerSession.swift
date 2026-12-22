import Foundation

struct DialerSession: Equatable, Sendable {
    var leadIDs: [String]
    var currentIndex: Int
    var completedIDs: [String]
    var skippedIDs: [String]
    var isPaused: Bool
    var attempted: Int
    var reached: Int
    var interested: Int
    var selectedOutcome: CallOutcome?
    var notes: String
    var currentSaved: Bool
    var lastCallLeadID: String?
    var activeLeadID: String?
    var completedOutcomes: [String: String]

    var currentLeadID: String? {
        guard leadIDs.indices.contains(currentIndex) else { return nil }
        return leadIDs[currentIndex]
    }

    var isViewingCompletedLead: Bool {
        guard let currentLeadID else { return false }
        return completedIDs.contains(currentLeadID)
    }

    func recordedOutcome(for leadID: String) -> CallOutcome? {
        CallOutcome.parse(lastOutcome: completedOutcomes[leadID])
    }

    var remainingCount: Int {
        max(leadIDs.count - completedIDs.count, 0)
    }

    static func start(leadIDs: [String]) -> DialerSession {
        DialerSession(
            leadIDs: leadIDs,
            currentIndex: 0,
            completedIDs: [],
            skippedIDs: [],
            isPaused: false,
            attempted: 0,
            reached: 0,
            interested: 0,
            selectedOutcome: nil,
            notes: "",
            currentSaved: false,
            lastCallLeadID: nil,
            activeLeadID: leadIDs.first,
            completedOutcomes: [:]
        )
    }
}
