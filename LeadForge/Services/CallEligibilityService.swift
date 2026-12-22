import Foundation

enum CallEligibilityService {
    static func snapshot(
        for lead: Business,
        settings: CallQueueSettings,
        now: Date = Date(),
        earlyCallOverride: Bool = false
    ) -> CallEligibility {
        if lead.serverCallContractPresent {
            return serverSnapshot(
                for: lead,
                settings: settings,
                now: now,
                earlyCallOverride: earlyCallOverride
            )
        }

        var eligibility = deriveFromHistory(lead: lead, settings: settings, now: now)
        applyQueueRules(to: &eligibility, lead: lead, settings: settings, now: now, earlyCallOverride: earlyCallOverride)
        return eligibility
    }

    static func leads(
        in category: CallQueueCategory,
        from leads: [Business],
        settings: CallQueueSettings,
        now: Date = Date()
    ) -> [Business] {
        let matching = leads.filter { lead in
            belongs(lead, to: category, settings: settings, now: now)
        }
        return sort(matching, settings: settings, now: now)
    }

    static func readyToCallLeads(
        from leads: [Business],
        settings: CallQueueSettings,
        now: Date = Date(),
        earlyOverrideIDs: Set<String> = []
    ) -> [Business] {
        let matching = leads.filter { lead in
            isReadyToCall(
                lead,
                settings: settings,
                now: now,
                earlyCallOverride: earlyOverrideIDs.contains(lead.id)
            )
        }
        return sort(matching, settings: settings, now: now)
    }

    static func isReadyToCall(
        _ lead: Business,
        settings: CallQueueSettings,
        now: Date = Date(),
        earlyCallOverride: Bool = false
    ) -> Bool {
        let eligibility = snapshot(
            for: lead,
            settings: settings,
            now: now,
            earlyCallOverride: earlyCallOverride
        )
        return eligibility.isCallableNow && (
            eligibility.category == .neverContacted
                || eligibility.category == .eligibleForRetry
                || eligibility.category == .scheduledCallbacks
                || eligibility.category == .readyToCall
                || (earlyCallOverride && eligibility.category == .coolingDown)
        )
    }

    static func belongs(
        _ lead: Business,
        to category: CallQueueCategory,
        settings: CallQueueSettings,
        now: Date = Date()
    ) -> Bool {
        if lead.serverQueueCategoriesPresent {
            return lead.callQueueCategories.contains(category.rawValue)
                || lead.queueCategoryRaw == category.rawValue
        }
        let eligibility = snapshot(for: lead, settings: settings, now: now)
        return eligibility.category == category
            || (category == .readyToCall && isReadyToCall(lead, settings: settings, now: now))
    }

    private static func serverSnapshot(
        for lead: Business,
        settings: CallQueueSettings,
        now: Date,
        earlyCallOverride: Bool
    ) -> CallEligibility {
        let lastOutcome = CallOutcome.parse(lastOutcome: lead.lastOutcomeRaw)
        let nextEligible = lead.serverNextEligiblePresent ? lead.nextEligibleCallAt : lead.nextEligibleCallAt
        var eligibility = CallEligibility(
            lastAttemptAt: lead.lastAttemptAt,
            lastOutcome: lastOutcome,
            attemptCount: lead.attemptCount ?? 0,
            unansweredAttemptCount: lead.unansweredAttemptCount ?? 0,
            nextEligibleCallAt: nextEligible,
            phoneValid: lead.phoneValid ?? !(lead.phone ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            isCallableNow: false,
            category: nil,
            exclusionReason: nil,
            usesServerContract: true
        )

        if lead.serverQueueCategoriesPresent {
            eligibility.category = preferredCategory(from: lead.callQueueCategories, fallback: lead.queueCategoryRaw)
            let cooling = lead.callQueueCategories.contains(CallQueueCategory.coolingDown.rawValue)
                || eligibility.category == .coolingDown
            let ready = lead.callQueueCategories.contains(CallQueueCategory.readyToCall.rawValue)
                || lead.automaticCallingEligible == true
            eligibility.isCallableNow = ready || (earlyCallOverride && cooling)
            if cooling, !eligibility.isCallableNow {
                eligibility.exclusionReason = "Cooling down"
            } else if lead.requiresReview == true {
                eligibility.exclusionReason = lead.phoneInvalidReason ?? "Requires review"
            } else if lead.callbackPending == true, lead.followUpDate.map({ $0 > now }) == true {
                eligibility.exclusionReason = "Callback scheduled"
            }
            return eligibility
        }

        applyQueueRules(
            to: &eligibility,
            lead: lead,
            settings: settings,
            now: now,
            earlyCallOverride: earlyCallOverride
        )
        return eligibility
    }

    private static func preferredCategory(from categories: [String], fallback: String?) -> CallQueueCategory? {
        let parsed = categories.compactMap { CallQueueCategory(rawValue: $0) }
        if parsed.contains(.requiresReview) { return .requiresReview }
        if parsed.contains(.coolingDown) { return .coolingDown }
        if parsed.contains(.scheduledCallbacks) { return .scheduledCallbacks }
        if parsed.contains(.neverContacted) { return .neverContacted }
        if parsed.contains(.eligibleForRetry) { return .eligibleForRetry }
        if parsed.contains(.readyToCall) { return .readyToCall }
        return fallback.flatMap(CallQueueCategory.init(rawValue:))
    }

    private static func deriveFromHistory(
        lead: Business,
        settings: CallQueueSettings,
        now: Date
    ) -> CallEligibility {
        let attempts = lead.outreachHistory
            .compactMap { action -> (Date, CallOutcome)? in
                guard let outcome = CallOutcome.parse(from: action) else { return nil }
                return (action.occurredAt, outcome)
            }
            .sorted { $0.0 < $1.0 }

        let last = attempts.last
        let unanswered = attempts.filter { $0.1.isUnanswered }.count
        let lastOutcome = last?.1
        let lastAttempt = last?.0
        var nextEligible: Date?
        if let lastOutcome, let lastAttempt {
            switch lastOutcome {
            case .noAnswer:
                nextEligible = lastAttempt.addingTimeInterval(TimeInterval(settings.noAnswerHours * 3600))
            case .voicemail:
                nextEligible = lastAttempt.addingTimeInterval(TimeInterval(settings.voicemailHours * 3600))
            default:
                break
            }
        }

        let phoneCorrectedAfterWrongNumber: Bool = {
            guard lastOutcome == .wrongNumber, let lastAttempt else { return true }
            return lead.outreachHistory.contains {
                $0.occurredAt > lastAttempt && $0.notes.localizedCaseInsensitiveContains("Phone corrected")
            }
        }()

        return CallEligibility(
            lastAttemptAt: lastAttempt,
            lastOutcome: lastOutcome,
            attemptCount: attempts.count,
            unansweredAttemptCount: unanswered,
            nextEligibleCallAt: nextEligible,
            phoneValid: phoneCorrectedAfterWrongNumber && !(lead.phone ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            isCallableNow: false,
            category: nil,
            exclusionReason: nil,
            usesServerContract: false
        )
    }

    private static func applyQueueRules(
        to eligibility: inout CallEligibility,
        lead: Business,
        settings: CallQueueSettings,
        now: Date,
        earlyCallOverride: Bool
    ) {
        let phone = (lead.phone ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if lead.archived {
            eligibility.category = nil
            eligibility.isCallableNow = false
            eligibility.exclusionReason = "Archived"
            return
        }
        if phone.isEmpty {
            eligibility.phoneValid = false
            eligibility.category = .requiresReview
            eligibility.isCallableNow = false
            eligibility.exclusionReason = "No phone number"
            return
        }
        if !eligibility.phoneValid {
            eligibility.category = .requiresReview
            eligibility.isCallableNow = false
            eligibility.exclusionReason = lead.phoneInvalidReason ?? "Phone marked invalid"
            return
        }
        if lead.outreachStatus == .closedLost || eligibility.lastOutcome == .notInterested {
            eligibility.category = nil
            eligibility.isCallableNow = false
            eligibility.exclusionReason = "Closed — not interested"
            return
        }
        if lead.outreachStatus == .qualified || eligibility.lastOutcome == .interested {
            eligibility.category = nil
            eligibility.isCallableNow = false
            eligibility.exclusionReason = "Qualified — out of the cold-call queue"
            return
        }
        if let maxAttempts = settings.maxUnansweredAttempts,
           eligibility.unansweredAttemptCount >= maxAttempts,
           eligibility.lastOutcome?.isUnanswered == true {
            eligibility.category = .requiresReview
            eligibility.isCallableNow = false
            eligibility.exclusionReason = "Maximum unanswered attempts reached"
            return
        }

        let pendingCallback = lead.callbackPending == true
            || lead.outreachStatus == .followUpScheduled
            || eligibility.lastOutcome == .requestedCallback
        if pendingCallback {
            if let followUp = lead.followUpDate, followUp > now {
                eligibility.category = .scheduledCallbacks
                eligibility.isCallableNow = false
                if !lead.serverNextEligiblePresent {
                    eligibility.nextEligibleCallAt = followUp
                }
                eligibility.exclusionReason = "Callback scheduled"
                return
            }
            eligibility.category = .scheduledCallbacks
            eligibility.isCallableNow = true
            return
        }

        if eligibility.attemptCount == 0 && !lead.contacted {
            eligibility.category = .neverContacted
            eligibility.isCallableNow = true
            return
        }

        if eligibility.lastOutcome?.isUnanswered == true {
            if let next = eligibility.nextEligibleCallAt, next > now, !earlyCallOverride {
                eligibility.category = .coolingDown
                eligibility.isCallableNow = false
                eligibility.exclusionReason = "Cooling down"
                return
            }
            eligibility.category = .eligibleForRetry
            eligibility.isCallableNow = true
            return
        }

        eligibility.category = .readyToCall
        eligibility.isCallableNow = lead.automaticCallingEligible ?? true
    }

    private static func sort(
        _ leads: [Business],
        settings: CallQueueSettings,
        now: Date
    ) -> [Business] {
        leads.sorted { lhs, rhs in
            let left = snapshot(for: lhs, settings: settings, now: now)
            let right = snapshot(for: rhs, settings: settings, now: now)
            switch settings.priorityMode {
            case .newLeadsFirst:
                if (left.category == .neverContacted) != (right.category == .neverContacted) {
                    return left.category == .neverContacted
                }
            case .retriesFirst:
                if (left.category == .eligibleForRetry) != (right.category == .eligibleForRetry) {
                    return left.category == .eligibleForRetry
                }
            }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }
}
