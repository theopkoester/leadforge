import SwiftUI

struct CRMSidebarView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        List(selection: $viewModel.destination) {
            ForEach(CRMSidebarSection.allCases) { section in
                Section(section.title) {
                    ForEach(section.destinations) { destination in
                        NavigationLink(value: destination) {
                            Label {
                                HStack {
                                    Text(destination.title)
                                    Spacer()
                                    if let count = badgeCount(for: destination) {
                                        Text("\(count)")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                            .monospacedDigit()
                                    }
                                }
                            } icon: {
                                Image(systemName: destination.systemImage)
                            }
                        }
                        .tag(destination)
                    }
                }
            }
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
