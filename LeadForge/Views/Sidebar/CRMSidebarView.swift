import SwiftUI

struct CRMSidebarView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("LeadForge")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(LeadForgeTheme.primaryText)
                .padding(.horizontal, 14)
                .padding(.top, 14)
                .padding(.bottom, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(CRMSidebarSection.allCases) { section in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(section.title.uppercased())
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(LeadForgeTheme.sectionTitle)
                                .padding(.horizontal, 14)

                            ForEach(section.destinations) { destination in
                                sidebarButton(destination)
                            }
                        }
                    }
                }
                .padding(.bottom, 12)
            }

            Spacer(minLength: 0)

            if viewModel.usesAPI, let usage = viewModel.placesUsage {
                VStack(alignment: .leading, spacing: 4) {
                    Text("API usage")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LeadForgeTheme.mutedText)
                    Text("\(usage.requestCount) / \(usage.limit)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(LeadForgeTheme.bodyText)
                    ProgressView(
                        value: Double(min(usage.requestCount, usage.limit)),
                        total: Double(max(usage.limit, 1))
                    )
                    .tint(LeadForgeTheme.selectedAccent)
                }
                .padding(12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(LeadForgeTheme.sidebarBackground)
        .navigationTitle("LeadForge")
    }

    private func sidebarButton(_ destination: CRMDestination) -> some View {
        let selected = viewModel.destination == destination
        return Button {
            viewModel.destination = destination
        } label: {
            HStack(spacing: 8) {
                Image(systemName: destination.systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 16)
                Text(destination.title)
                    .font(.system(size: 13, weight: selected ? .semibold : .regular))
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let count = badgeCount(for: destination) {
                    Text("\(count)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(selected ? LeadForgeTheme.selectedAccent : LeadForgeTheme.mutedText)
                }
            }
            .foregroundStyle(selected ? LeadForgeTheme.selectedAccent : LeadForgeTheme.bodyText)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(selected ? LeadForgeTheme.selectedRowFill.opacity(0.18) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
            .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
    }

    private func badgeCount(for destination: CRMDestination) -> Int? {
        switch destination {
        case .inbox: return viewModel.inboxCount
        case .powerDialer: return viewModel.dialerSession?.remainingCount ?? viewModel.dialerQueueLeads.count
        case .searchHistory: return viewModel.searchHistory.count
        case .archived: return viewModel.archivedCount
        case .findLeads, .settings: return nil
        }
    }
}
