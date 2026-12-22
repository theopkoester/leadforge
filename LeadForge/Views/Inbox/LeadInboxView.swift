import SwiftUI

struct LeadInboxView: View {
    @Bindable var viewModel: AppViewModel
    @State private var showFilterSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            inboxToolbar
            ActiveFilterPillsRow(viewModel: viewModel, scope: .inbox)
                .padding(.horizontal, 12)
                .padding(.vertical, viewModel.filters.hasActiveInboxFilters ? 8 : 0)
            inboxSessionActions
            if viewModel.filteredLeads.isEmpty {
                emptyState
            } else {
                LeadSelectableList(
                    leads: viewModel.filteredLeads,
                    selectedLeadID: $viewModel.selectedLeadID
                ) { lead in
                    HStack(alignment: .top, spacing: 8) {
                        Button {
                            viewModel.toggleInboxLeadSelection(lead.id)
                        } label: {
                            Image(systemName: viewModel.selectedLeadIDs.contains(lead.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(viewModel.selectedLeadID == lead.id ? Color.white : LeadForgeTheme.selectedAccent)
                        }
                        .buttonStyle(.plain)
                        LeadCompactRow(lead: lead)
                    }
                }
            }
        }
        .background(LeadForgeTheme.listBackground)
        .navigationTitle("Lead Inbox")
        .sheet(isPresented: $showFilterSheet) {
            InboxFilterSheet(viewModel: viewModel, scope: .inbox)
        }
        .toolbar { inboxCommands }
    }

    private var inboxToolbar: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Search leads", text: $viewModel.filters.searchText)
                .textFieldStyle(LeadForgeTextFieldStyle())

            HStack(spacing: 8) {
                Button {
                    showFilterSheet = true
                } label: {
                    Label("Filters", systemImage: "line.3.horizontal.decrease")
                }
                .buttonStyle(SecondaryButtonStyle())

                Menu {
                    ForEach(LeadSortOption.allCases) { option in
                        Button(option.label) {
                            viewModel.sortOption = option
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(viewModel.sortOption.label)
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                    }
                    .font(.system(size: 12, weight: .semibold))
                }
                .menuStyle(.borderlessButton)

                Spacer(minLength: 4)

                Text("\(viewModel.filteredLeads.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var inboxSessionActions: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button("Add selected to Power Dialer") {
                viewModel.addSelectedLeadsToDialerSession()
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(viewModel.selectedLeadIDs.isEmpty)

            Button("Start Dialer from filtered results") {
                viewModel.startDialerSessionFromInboxResults()
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(viewModel.filteredLeads.isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    @ToolbarContentBuilder
    private var inboxCommands: some ToolbarContent {
        ToolbarItemGroup {
            Button {
                Task { await viewModel.refreshLeads() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .disabled(viewModel.isLoading || viewModel.isSearching)
        }
    }

    private var emptyState: some View {
        ContentUnavailableView(
            viewModel.usesAPI ? "No leads loaded" : "No leads match this view",
            systemImage: "tray",
            description: Text(viewModel.usesAPI && viewModel.lastError != nil
                ? "Could not reach the LeadFinder API. Check your connection and try Refresh."
                : "Run a search or adjust filters to fill your lead inbox.")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct LeadCompactRow: View {
    let lead: Business
    @Environment(\.leadRowSelected) private var isSelected

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(lead.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.white : LeadForgeTheme.primaryText)
                    .lineLimit(1)
                Spacer(minLength: 6)
                CompactStatusChip(
                    text: LeadFormatting.contactStatusLabel(lead),
                    variant: lead.contacted ? lead.outreachStatus.badgeVariant : .neutral
                )
            }

            Text(LeadFormatting.categoryLocation(lead))
                .font(.system(size: 11))
                .foregroundStyle(isSelected ? Color.white.opacity(0.86) : LeadForgeTheme.mutedText)
                .lineLimit(1)

            CompactStatusChip(
                text: lead.websiteType.displayLabel,
                variant: LeadFormatting.websiteBadgeVariant(lead)
            )
        }
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
