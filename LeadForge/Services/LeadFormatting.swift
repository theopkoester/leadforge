import Foundation

enum LeadFormatting {
    static func leadMeta(_ lead: Business) -> String {
        let phone = lead.phone ?? "No phone"
        let location = locationLabel(lead)
        return "\(phone)  |  \(location)"
    }

    static func locationLabel(_ lead: Business) -> String {
        let location = [lead.city, lead.state].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
        return location.isEmpty ? "No location" : location
    }

    static func categoryLocation(_ lead: Business) -> String {
        let category = {
            let keyword = lead.searchKeyword?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return keyword.isEmpty ? "Uncategorized" : keyword
        }()
        return "\(category) · \(locationLabel(lead))"
    }

    static func contactStatusLabel(_ lead: Business) -> String {
        lead.contacted ? lead.outreachStatus.rawValue : "Not contacted"
    }

    static func mapsURL(for lead: Business) -> URL? {
        if let raw = lead.googleMapsURL, let url = URL(string: raw), !raw.isEmpty {
            return url
        }
        let query = [lead.name, lead.address, lead.city, lead.state]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        guard !query.isEmpty,
              let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return nil
        }
        return URL(string: "https://maps.apple.com/?q=\(encoded)")
    }

    static func compactAuditSummary(_ lead: Business) -> String {
        websiteSummary(lead)
    }

    static func storedWebsiteURL(for lead: Business) -> URL? {
        let raw = lead.displayWebsite.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return nil }
        if let url = URL(string: raw), url.scheme != nil {
            return url
        }
        return URL(string: "https://\(raw)")
    }

    static func storedMapsURL(for lead: Business) -> URL? {
        guard let raw = lead.googleMapsURL?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else {
            return nil
        }
        return URL(string: raw)
    }

    static func websiteSummary(_ lead: Business) -> String {
        if lead.websiteType == .unverified {
            return "Website could not be verified. The site returned a bot block or challenge."
        }
        guard let analysis = lead.websiteAnalysis, analysis.hasWebsite else {
            return "No website found. Strong fit for a web presence pitch."
        }
        if analysis.isFacebookOnly {
            return "Facebook-only presence. Pitch a dedicated site and lead capture."
        }
        if analysis.isBroken {
            return "Website appears broken or unreachable. High urgency outreach."
        }

        var issues: [String] = []
        if !analysis.hasSSL { issues.append("no SSL") }
        if analysis.isMobileFriendly == false { issues.append("weak mobile UX") }
        if !analysis.hasContactForm { issues.append("no obvious contact form") }

        if issues.isEmpty {
            return "Website appears functional. Lower immediate outreach priority."
        }
        return "Opportunity: \(issues.joined(separator: ", "))."
    }

    static func websiteBadgeVariant(_ lead: Business) -> BadgeVariant {
        if lead.websiteType == .unverified {
            return .warning
        }
        if !lead.hasWebsite || [.missing, .facebookOnly, .socialOnly, .broken].contains(lead.websiteType) {
            return .danger
        }
        if lead.websiteType == .missingSSL || lead.websiteQualityScore <= 75 {
            return .warning
        }
        return .success
    }

    static func priorityBadgeText(_ lead: Business) -> String {
        let priority = lead.priorityScore.rawValue
        return lead.manualPriority ? "\(priority) Manual" : priority
    }

    static func auditSummary(_ lead: Business) -> String {
        if lead.websiteType == .unverified {
            return "- Website could not be verified\n- The site returned a bot block or challenge"
        }
        guard let analysis = lead.websiteAnalysis, analysis.hasWebsite else {
            return "- No website found\n- Pitch a professional local website and quote request flow"
        }

        var findings: [String] = []
        if analysis.isFacebookOnly {
            findings.append("Google profile points to Facebook instead of a standalone website")
        } else if analysis.websiteType == .socialOnly {
            findings.append("Google profile points to a social/profile page instead of a website")
        } else if analysis.isBroken {
            findings.append("Website appears broken or unreachable")
        }
        if !analysis.hasSSL { findings.append("No SSL detected") }
        if analysis.isMobileFriendly == false {
            findings.append("Weak mobile UX signal: no viewport meta tag found")
        }
        if !analysis.hasContactForm {
            findings.append("No contact form detected on the homepage")
        }
        if let statusCode = analysis.statusCode, statusCode >= 300 {
            findings.append("Website returned HTTP \(statusCode)")
        }
        if let loadError = analysis.loadError {
            findings.append("Load issue: \(loadError)")
        }
        if findings.isEmpty {
            findings.append("Website appears functional; prioritize only if other sales signals are strong")
        }
        return findings.map { "- \($0)" }.joined(separator: "\n")
    }

    static func formattedDate(_ date: Date?) -> String {
        guard let date else { return "unknown" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        return formatter.string(from: date)
    }

    static func formattedTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy  h:mm a"
        return formatter.string(from: date)
    }

    static func relativeTimestamp(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    static func followUpLabel(_ date: Date?) -> String {
        guard let date else { return "Not scheduled" }
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let startOfFollowUp = calendar.startOfDay(for: date)
        let dayDiff = calendar.dateComponents([.day], from: startOfToday, to: startOfFollowUp).day ?? 0

        switch dayDiff {
        case ..<0:
            return "Overdue · \(formattedDate(date))"
        case 0:
            return "Due today"
        case 1:
            return "Due tomorrow"
        default:
            return "Due \(formattedDate(date))"
        }
    }

    static func isFollowUpOverdue(_ date: Date?) -> Bool {
        guard let date else { return false }
        return Calendar.current.startOfDay(for: date) < Calendar.current.startOfDay(for: Date())
    }

    static func historyTooltip(_ entry: SearchHistoryEntry) -> String {
        let source = entry.useSampleData ? "sample data" : "Google Places"
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        var text = "\(entry.resultCount) result(s) from \(source). Status: \(entry.status.rawValue). Last searched \(formatter.string(from: entry.searchedAt))."
        if let error = entry.errorMessage, !error.isEmpty {
            text += " Error: \(error)"
        }
        return text
    }
}

enum LeadSorting {
    static func sorted(_ leads: [Business], by option: LeadSortOption) -> [Business] {
        switch option {
        case .updatedDesc:
            return leads.sorted { timestamp($0) > timestamp($1) }
        case .updatedAsc:
            return leads.sorted { timestamp($0) < timestamp($1) }
        case .priority:
            return leads.sorted {
                if $0.priorityScore.rank != $1.priorityScore.rank {
                    return $0.priorityScore.rank < $1.priorityScore.rank
                }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        case .scoreAsc:
            return leads.sorted {
                if $0.websiteQualityScore != $1.websiteQualityScore {
                    return $0.websiteQualityScore < $1.websiteQualityScore
                }
                return $0.priorityScore.rank < $1.priorityScore.rank
            }
        case .scoreDesc:
            return leads.sorted { $0.websiteQualityScore > $1.websiteQualityScore }
        case .notContacted:
            return leads.sorted {
                if $0.contacted != $1.contacted { return !$0.contacted && $1.contacted }
                if $0.priorityScore.rank != $1.priorityScore.rank {
                    return $0.priorityScore.rank < $1.priorityScore.rank
                }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        case .nameAsc:
            return leads.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .recommended:
            return leads.sorted {
                if $0.contacted != $1.contacted { return $0.contacted && !$1.contacted ? false : true }
                if $0.priorityScore.rank != $1.priorityScore.rank {
                    return $0.priorityScore.rank < $1.priorityScore.rank
                }
                if $0.websiteQualityScore != $1.websiteQualityScore {
                    return $0.websiteQualityScore < $1.websiteQualityScore
                }
                if $0.createdAt != $1.createdAt {
                    return $0.createdAt > $1.createdAt
                }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
    }

    private static func timestamp(_ lead: Business) -> TimeInterval {
        (lead.updatedAt).timeIntervalSince1970
    }
}

enum LeadFiltering {
    static func apply(_ leads: [Business], filters: LeadFilters) -> [Business] {
        leads.filter { lead in
            if let archived = filters.archived {
                if archived && !lead.archived { return false }
                if !archived && lead.archived { return false }
            }

            if !filters.searchKeyword.isEmpty,
               lead.searchKeyword?.localizedCaseInsensitiveContains(filters.searchKeyword) != true {
                return false
            }
            if !filters.selectedCategories.isEmpty {
                let keyword = lead.searchKeyword ?? ""
                let matched = filters.selectedCategories.contains {
                    $0.compare(keyword, options: .caseInsensitive) == .orderedSame
                }
                if !matched { return false }
            }
            if !filters.city.isEmpty,
               lead.city?.localizedCaseInsensitiveCompare(filters.city) != .orderedSame {
                return false
            }
            if !filters.state.isEmpty,
               lead.state?.localizedCaseInsensitiveCompare(filters.state) != .orderedSame {
                return false
            }
            if !filters.priorityScores.isEmpty, !filters.priorityScores.contains(lead.priorityScore) {
                return false
            }
            if let hasWebsite = filters.hasWebsite, lead.hasWebsite != hasWebsite {
                return false
            }
            if !filters.websiteTypes.isEmpty, !filters.websiteTypes.contains(lead.websiteType) {
                return false
            }
            if !filters.websiteQualities.isEmpty,
               !filters.websiteQualities.contains(where: { $0.contains(lead.websiteQualityScore) }) {
                return false
            }
            if !filters.contactedValues.isEmpty, !filters.contactedValues.contains(lead.contacted) {
                return false
            }
            if !filters.outreachStatuses.isEmpty, !filters.outreachStatuses.contains(lead.outreachStatus) {
                return false
            }
            if filters.recentlyAdded {
                let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date.distantPast
                if lead.createdAt < cutoff { return false }
            }
            if !filters.searchText.isEmpty {
                let query = filters.searchText.lowercased()
                let haystack = [
                    lead.name,
                    lead.phone,
                    lead.address,
                    lead.displayWebsite,
                    lead.combinedNotes(),
                ]
                .compactMap { $0 }
                .joined(separator: " ")
                .lowercased()
                if !haystack.contains(query) { return false }
            }
            return true
        }
    }
}
