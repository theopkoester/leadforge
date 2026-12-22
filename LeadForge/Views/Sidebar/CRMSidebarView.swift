import SwiftUI

struct CRMSidebarView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        Group {
            #if os(macOS)
            List(selection: $viewModel.destination) {
                sidebarSections
            }
            #else
            List {
                sidebarSections
            }
            #endif
        }
        .listStyle(.sidebar)
        .navigationTitle("LeadForge")
        .safeAreaInset(edge: .bottom) {
            if viewModel.usesAPI, let usage = viewModel.placesUsage {
                VStack(alignment: .leading, spacing: 4) {
                    Text("API requests")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("\(usage.requestCount) / \(usage.limit)")
                        .font(.caption.monospacedDigit())
                    ProgressView(
                        value: Double(min(usage.requestCount, usage.limit)),
                        total: Double(max(usage.limit, 1))
                    )
                }
                .padding(12)
            }
        }
    }

    @ViewBuilder
    private var sidebarSections: some View {
        ForEach(CRMSidebarSection.allCases) { section in
            Section(section.title) {
                ForEach(section.destinations) { destination in
                    #if os(macOS)
                    sidebarRow(destination)
                        .tag(destination)
                    #else
                    Button {
                        viewModel.destination = destination
                    } label: {
                        sidebarRow(destination)
                    }
                    .listRowBackground(viewModel.destination == destination ? Color.accentColor.opacity(0.15) : Color.clear)
                    #endif
                }
            }
        }
    }

    @ViewBuilder
    private func sidebarRow(_ destination: CRMDestination) -> some View {
        if let count = badgeCount(for: destination) {
            Label(destination.title, systemImage: destination.systemImage)
                .badge(count)
        } else {
            Label(destination.title, systemImage: destination.systemImage)
        }
    }

    private func badgeCount(for destination: CRMDestination) -> Int? {
        switch destination {
        case .today: return viewModel.todayLeads.count
        case .inbox: return viewModel.inboxCount
        case .callQueue: return viewModel.callQueueLeads.count
        case .pipeline: return viewModel.inboxCount
        case .searchHistory: return viewModel.searchHistory.count
        case .archived: return viewModel.archivedCount
        case .findLeads, .settings: return nil
        }
    }
}
