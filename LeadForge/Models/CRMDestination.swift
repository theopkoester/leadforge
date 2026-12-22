import Foundation

enum CRMDestination: String, CaseIterable, Identifiable, Hashable, Sendable {
    case inbox
    case powerDialer
    case findLeads
    case searchHistory
    case archived
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .inbox: return "Lead Inbox"
        case .powerDialer: return "Power Dialer"
        case .findLeads: return "Find Leads"
        case .searchHistory: return "Search History"
        case .archived: return "Archived"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .inbox: return "tray.full"
        case .powerDialer: return "phone.connection"
        case .findLeads: return "magnifyingglass"
        case .searchHistory: return "clock.arrow.circlepath"
        case .archived: return "archivebox"
        case .settings: return "gearshape"
        }
    }

    var section: CRMSidebarSection {
        switch self {
        case .inbox, .powerDialer:
            return .workspace
        case .findLeads, .searchHistory:
            return .discovery
        case .archived, .settings:
            return .management
        }
    }
}

enum CRMSidebarSection: String, CaseIterable, Identifiable, Sendable {
    case workspace
    case discovery
    case management

    var id: String { rawValue }

    var title: String {
        switch self {
        case .workspace: return "Workspace"
        case .discovery: return "Discovery"
        case .management: return "Management"
        }
    }

    var destinations: [CRMDestination] {
        CRMDestination.allCases.filter { $0.section == self }
    }
}

enum LeadFilterScope: String, Sendable {
    case inbox
    case dialer
}

enum DialerEligibilityScope: String, CaseIterable, Identifiable, Sendable {
    case allEligible = "All eligible"
    case neverContacted = "Never contacted"
    case eligibleRetries = "Eligible retries"

    var id: String { rawValue }
}
