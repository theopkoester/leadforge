import Foundation

enum LeadMapper {
    static func mapLead(_ dto: LeadDTO) -> Business {
        let analysis: WebsiteAnalysis?
        if let analysisDTO = dto.websiteAnalysis {
            let websiteType = WebsiteType.parse(analysisDTO.websiteType)
                ?? WebsiteType.parse(dto.websiteType)
                ?? .missing
            analysis = WebsiteAnalysis(
                url: analysisDTO.url,
                hasWebsite: analysisDTO.hasWebsite,
                websiteType: websiteType,
                isFacebookOnly: analysisDTO.isFacebookOnly,
                isBroken: analysisDTO.isBroken,
                hasSSL: analysisDTO.hasSSL,
                isMobileFriendly: analysisDTO.isMobileFriendly,
                hasContactForm: analysisDTO.hasContactForm,
                statusCode: analysisDTO.statusCode,
                finalURL: analysisDTO.finalURL,
                pageTitle: analysisDTO.pageTitle,
                loadError: analysisDTO.loadError,
                notes: analysisDTO.notes
            )
        } else if let websiteType = WebsiteType.parse(dto.websiteType) {
            analysis = WebsiteAnalysis(
                url: dto.website,
                hasWebsite: dto.hasWebsite,
                websiteType: websiteType
            )
        } else {
            analysis = nil
        }

        return Business(
            id: dto.id,
            name: dto.businessName,
            phone: dto.phone,
            address: dto.address,
            websiteURL: dto.website,
            googleMapsURL: dto.googleMapsURL,
            searchKeyword: dto.searchKeyword,
            searchId: dto.searchId,
            city: dto.city,
            state: dto.state,
            websiteAnalysis: analysis,
            websiteQualityScore: dto.websiteQualityScore,
            priorityScore: Priority(rawValue: dto.priorityScore) ?? .unscored,
            manualPriority: dto.manualPriority,
            notes: dto.notes,
            contacted: dto.contacted,
            outreachStatus: OutreachStatus(rawValue: dto.outreachStatus) ?? .new,
            nextAction: dto.nextAction.flatMap { NextAction(rawValue: $0) },
            followUpDate: dto.followUpDate,
            outreachHistory: mergedHistory(from: dto),
            archived: dto.archived,
            archivedAt: dto.archivedAt,
            createdAt: dto.createdAt,
            updatedAt: dto.updatedAt,
            email: dto.resolvedEmail,
            contactName: dto.contactName,
            lastAttemptAt: dto.lastCallAttemptAt,
            lastOutcomeRaw: dto.lastCallOutcome,
            lastOutcomeAt: dto.lastCallOutcomeAt,
            attemptCount: dto.callAttemptCount,
            unansweredAttemptCount: dto.consecutiveUnansweredAttempts,
            nextEligibleCallAt: dto.nextEligibleCallAt,
            phoneValid: dto.phoneValid,
            phoneInvalidReason: dto.phoneInvalidReason,
            automaticCallingEligible: dto.automaticCallingEligible,
            requiresReview: dto.requiresReview,
            callbackPending: dto.callbackPending,
            callingEligibilityRaw: dto.automaticCallingEligible.map { $0 ? "eligible" : "ineligible" },
            queueCategoryRaw: dto.callQueueCategory ?? dto.callQueueCategories.first,
            callQueueCategories: dto.callQueueCategories,
            callOutcomeIDs: dto.callOutcomes.map(\.outcomeId).filter { !$0.isEmpty },
            serverCallContractPresent: dto.hasCallQueueContract,
            serverNextEligiblePresent: dto.hasNextEligibleCallAtKey,
            serverQueueCategoriesPresent: dto.hasCallQueueCategoriesKey
        )
    }

    private static func mergedHistory(from dto: LeadDTO) -> [OutreachAction] {
        var history = dto.outreachHistory.map(mapOutreachAction)
        let existingIDs = Set(history.map(\.apiActionId))
        for record in dto.callOutcomes {
            let outcomeID = record.outcomeId
            guard !outcomeID.isEmpty, !existingIDs.contains(outcomeID) else { continue }
            let parsed = CallOutcome.parse(lastOutcome: record.outcome)
            let notes: String = {
                let extra = record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
                if let parsed {
                    return extra.isEmpty ? "Outcome: \(parsed.rawValue)" : "Outcome: \(parsed.rawValue). \(extra)"
                }
                return extra.isEmpty ? record.outcome : "\(record.outcome). \(extra)"
            }()
            history.append(
                OutreachAction(
                    id: UUID(uuidString: outcomeID) ?? UUID(),
                    apiActionId: outcomeID,
                    actionType: parsed?.persistedActionType ?? .other,
                    notes: notes,
                    occurredAt: record.occurredAt ?? Date()
                )
            )
        }
        return history.sorted { $0.occurredAt < $1.occurredAt }
    }

    static func mapOutreachAction(_ dto: OutreachActionDTO) -> OutreachAction {
        let apiActionId = dto.actionId ?? ""
        let localID = UUID(uuidString: apiActionId) ?? UUID()
        let mappedType: OutreachActionType = {
            if let type = OutreachActionType(rawValue: dto.actionType) {
                return type
            }
            if dto.actionType.compare("Left Voicemail", options: .caseInsensitive) == .orderedSame
                || dto.actionType.compare("Voicemail", options: .caseInsensitive) == .orderedSame {
                return .voicemail
            }
            return .other
        }()
        var notes = dto.notes
        if OutreachActionType(rawValue: dto.actionType) == nil,
           CallOutcome.parse(lastOutcome: dto.actionType) != nil,
           !notes.localizedCaseInsensitiveContains("Outcome:") {
            notes = notes.isEmpty ? "Outcome: \(dto.actionType)" : "Outcome: \(dto.actionType). \(notes)"
        }
        return OutreachAction(
            id: localID,
            apiActionId: apiActionId,
            actionType: mappedType,
            notes: notes,
            occurredAt: dto.occurredAt ?? Date()
        )
    }

    static func mapSearch(_ dto: SearchDTO) -> SearchHistoryEntry {
        let searchedAt = dto.completedAt ?? dto.updatedAt ?? dto.createdAt ?? Date()
        return SearchHistoryEntry(
            id: dto.id,
            keyword: dto.keyword,
            city: dto.city,
            state: dto.state,
            limit: dto.limit,
            resultCount: dto.resultCount,
            useSampleData: dto.useSampleData,
            searchedAt: searchedAt,
            status: SearchStatus(rawValue: dto.status) ?? .completed,
            errorMessage: dto.errorMessage
        )
    }
}
