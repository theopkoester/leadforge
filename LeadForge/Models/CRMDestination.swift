import Foundation

enum CRMDestination: String, CaseIterable, Identifiable, Hashable, Sendable {
    case today
    case inbox
    case callQueue
    case pipeline
    case findLeads
    case searchHistory
    case archived
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "Today"
        case .inbox: return "Lead Inbox"
        case .callQueue: return "Call Queue"
        case .pipeline: return "Sales Pipeline"
        case .findLeads: return "Find Leads"
        case .searchHistory: return "Search History"
        case .archived: return "Archived Leads"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .today: return "sun.max"
        case .inbox: return "tray.full"
        case .callQueue: return "phone.arrow.up.right"
        case .pipeline: return "rectangle.split.3x1"
        case .findLeads: return "magnifyingglass"
        case .searchHistory: return "clock.arrow.circlepath"
        case .archived: return "archivebox"
        case .settings: return "gearshape"
        }
    }

    var section: CRMSidebarSection {
        switch self {
        case .today, .inbox, .callQueue, .pipeline:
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
