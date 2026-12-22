import Foundation

enum LeadMapper {
    static func mapLead(_ dto: LeadDTO) -> Business {
        let analysis = dto.websiteAnalysis.map { analysisDTO -> WebsiteAnalysis in
            let websiteType = WebsiteType(rawValue: analysisDTO.websiteType) ?? .missing
            return WebsiteAnalysis(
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
            outreachHistory: dto.outreachHistory.map(mapOutreachAction),
            archived: dto.archived,
            archivedAt: dto.archivedAt,
            createdAt: dto.createdAt,
            updatedAt: dto.updatedAt
        )
    }

    static func mapOutreachAction(_ dto: OutreachActionDTO) -> OutreachAction {
        let apiActionId = dto.actionId ?? ""
        let localID = UUID(uuidString: apiActionId) ?? UUID()
        return OutreachAction(
            id: localID,
            apiActionId: apiActionId,
            actionType: OutreachActionType(rawValue: dto.actionType) ?? .other,
            notes: dto.notes,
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
