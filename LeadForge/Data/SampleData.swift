import Foundation

enum SampleData {
    static let defaultSearchHistory: [SearchHistoryEntry] = [
        SearchHistoryEntry(
            keyword: "roofing",
            city: "Lakeland",
            state: "FL",
            limit: 20,
            resultCount: 10,
            useSampleData: true,
            searchedAt: daysAgo(1)
        ),
        SearchHistoryEntry(
            keyword: "electrical",
            city: "Lakeland",
            state: "FL",
            limit: 20,
            resultCount: 8,
            useSampleData: true,
            searchedAt: daysAgo(3)
        ),
        SearchHistoryEntry(
            keyword: "plumbing",
            city: "Lakeland",
            state: "FL",
            limit: 20,
            resultCount: 7,
            useSampleData: true,
            searchedAt: daysAgo(5)
        ),
    ]

    static func seededLeads() -> [Business] {
        makeLeads(keyword: "roofing", city: "Lakeland", state: "FL")
    }

    static func makeLeads(keyword: String, city: String, state: String, limit: Int = 20) -> [Business] {
        let location = "\(city), \(state)"
        let templates: [(String, String, String, WebsiteAnalysis, Priority, Int, Bool, Bool, [String], OutreachStatus, [OutreachAction], NextAction?, Date?, Bool, Int)] = [
            (
                "\(city) \(keyword.capitalized) Pros",
                "(863) 555-0100",
                "100 Main St, \(location)",
                WebsiteAnalysis(hasWebsite: false, websiteType: .missing),
                .high, 15, false, false, [], .new, [], .callDecisionMaker, daysFromNow(7), false, 0
            ),
            (
                "Central \(state) \(keyword.capitalized)",
                "(863) 555-0200",
                "200 Orange Ave, \(location)",
                WebsiteAnalysis(
                    url: "https://www.facebook.com/example-business",
                    hasWebsite: true,
                    websiteType: .facebookOnly,
                    isFacebookOnly: true,
                    hasSSL: true
                ),
                .high, 35, false, false, [], .new, [], .sendWebsiteAudit, daysFromNow(5), false, 1
            ),
            (
                "Modern \(keyword.capitalized) Company",
                "(863) 555-0300",
                "300 Lake Dr, \(location)",
                WebsiteAnalysis(
                    url: "https://example.com",
                    hasWebsite: true,
                    websiteType: .businessWebsite,
                    hasSSL: true,
                    isMobileFriendly: true,
                    hasContactForm: true,
                    finalURL: "https://example.com"
                ),
                .low, 88, false, false, [], .new, [], nil, nil, false, 2
            ),
            (
                "Sunshine \(keyword.capitalized) LLC",
                "(863) 555-0400",
                "410 South Blvd, \(location)",
                WebsiteAnalysis(
                    url: "http://sunshine-roof.local",
                    hasWebsite: true,
                    websiteType: .missingSSL,
                    hasSSL: false,
                    isMobileFriendly: false,
                    hasContactForm: false,
                    finalURL: "http://sunshine-roof.local"
                ),
                .medium, 62, false, false, ["Owner prefers morning calls"], .qualified, [], .emailIntro, daysFromNow(3), false, 0
            ),
            (
                "Bay Area \(keyword.capitalized)",
                "(863) 555-0500",
                "520 Bay St, \(location)",
                WebsiteAnalysis(
                    url: "https://oldsite.example.net",
                    hasWebsite: true,
                    websiteType: .broken,
                    isBroken: true,
                    finalURL: "https://oldsite.example.net",
                    loadError: "Connection timed out"
                ),
                .high, 28, false, false, [], .new, [], .callDecisionMaker, daysFromNow(4), false, 0
            ),
            (
                "Heritage Home \(keyword.capitalized)",
                "(863) 555-0600",
                "88 Heritage Ln, \(location)",
                WebsiteAnalysis(
                    url: "https://heritage-home.example.com",
                    hasWebsite: true,
                    websiteType: .businessWebsite,
                    hasSSL: true,
                    isMobileFriendly: true,
                    hasContactForm: false,
                    finalURL: "https://heritage-home.example.com"
                ),
                .medium, 71, false, true,
                ["Spoke with office manager", "Interested in audit"],
                .contacted,
                [
                    OutreachAction(actionType: .called, notes: "Left message with reception.", occurredAt: daysAgo(2)),
                    OutreachAction(actionType: .emailed, notes: "Sent intro and audit overview.", occurredAt: daysAgo(1)),
                ],
                .followUp, daysFromNow(2), false, 0
            ),
            (
                "Premier \(keyword.capitalized) Group",
                "(863) 555-0700",
                "1200 Premier Pkwy, \(location)",
                WebsiteAnalysis(hasWebsite: false, websiteType: .missing),
                .high, 12, false, false, [], .new, [], .callDecisionMaker, daysFromNow(6), false, 0
            ),
            (
                "Coastal \(keyword.capitalized) Services",
                "(863) 555-0800",
                "75 Coastal Way, \(location)",
                WebsiteAnalysis(
                    url: "https://instagram.com/coastal_roof",
                    hasWebsite: true,
                    websiteType: .socialOnly,
                    hasSSL: true,
                    finalURL: "https://instagram.com/coastal_roof"
                ),
                .high, 40, false, false, [], .new, [], .sendWebsiteAudit, daysFromNow(8), false, 0
            ),
            (
                "Legacy \(keyword.capitalized) Inc",
                "(863) 555-0900",
                "900 Industrial Rd, \(location)",
                WebsiteAnalysis(
                    url: "https://legacy-roof.com",
                    hasWebsite: true,
                    websiteType: .businessWebsite,
                    hasSSL: true,
                    isMobileFriendly: false,
                    hasContactForm: true,
                    statusCode: 200,
                    finalURL: "https://legacy-roof.com"
                ),
                .low, 82, false, true,
                ["Not a fit right now"],
                .closedLost,
                [OutreachAction(actionType: .called, notes: "Owner declined for now.", occurredAt: daysAgo(4))],
                nil, nil, false, 0
            ),
            (
                "Quick Fix \(keyword.capitalized)",
                "(863) 555-1000",
                "15 Quick Ln, \(location)",
                WebsiteAnalysis(hasWebsite: false, websiteType: .missing),
                .high, 18, false, false, [], .new, [], nil, nil, true, 2
            ),
        ]

        return templates.prefix(limit).enumerated().map { index, template in
            let mapsURL = "https://maps.google.com/?cid=sample-\(index)"
            let created = daysAgo(template.14)
            let updated = daysAgo(max(0, template.14 - 1))
            let isArchived = template.13
            return Business(
                id: "sample-\(city.lowercased())-\(state.lowercased())-\(keyword.lowercased())-\(index)",
                name: template.0,
                phone: template.1,
                address: template.2,
                websiteURL: template.3.url,
                googleMapsURL: mapsURL,
                searchKeyword: keyword,
                searchId: nil,
                city: city,
                state: state,
                websiteAnalysis: template.3,
                websiteQualityScore: template.5,
                priorityScore: template.4,
                manualPriority: template.6,
                notes: template.8,
                contacted: template.7,
                outreachStatus: template.9,
                nextAction: template.11,
                followUpDate: template.12,
                outreachHistory: template.10,
                archived: isArchived,
                archivedAt: isArchived ? daysAgo(1) : nil,
                createdAt: created,
                updatedAt: updated
            )
        }
    }

    private static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
    }

    private static func daysFromNow(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
    }

    private static func keywordTitle(_ keyword: String) -> String {
        keyword.prefix(1).uppercased() + keyword.dropFirst()
    }
}
