import SwiftUI

struct LeadCardView: View {
    let lead: Business
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(lead.name)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(LeadForgeTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                BadgeView(text: LeadFormatting.priorityBadgeText(lead), variant: lead.priorityScore.badgeVariant)
                BadgeView(text: lead.websiteType.displayLabel, variant: LeadFormatting.websiteBadgeVariant(lead))
                BadgeView(text: "\(lead.websiteQualityScore)/100", variant: .score)
            }

            Text(LeadFormatting.leadMeta(lead))
                .font(.subheadline)
                .foregroundStyle(LeadForgeTheme.bodyText)

            Text(LeadFormatting.websiteSummary(lead))
                .font(.subheadline)
                .foregroundStyle(LeadForgeTheme.mutedText)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Text("Updated \(LeadFormatting.formattedDate(lead.updatedAt))")
                    .font(.caption)
                    .foregroundStyle(LeadForgeTheme.mutedText)
                Spacer()
                BadgeView(
                    text: lead.contacted ? "Contacted" : "Not Contacted",
                    variant: lead.contacted ? .success : .danger
                )
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isSelected ? Color(red: 0.075, green: 0.125, blue: 0.200) : LeadForgeTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(isSelected ? LeadForgeTheme.selectedCardBorder : LeadForgeTheme.cardBorder, lineWidth: 1)
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct LeadInboxView: View {
    @Bindable var viewModel: AppViewModel
    var columnVisibility: Binding<NavigationSplitViewVisibility>?
    var showLeadFinder: Binding<Bool>?

    @State private var showFilterSheet = false
    @State private var showHistorySheet = false

    init(
        viewModel: AppViewModel,
        columnVisibility: Binding<NavigationSplitViewVisibility>? = nil,
        showLeadFinder: Binding<Bool>? = nil
    ) {
        self.viewModel = viewModel
        self.columnVisibility = columnVisibility
        self.showLeadFinder = showLeadFinder
    }

    var body: some View {
        inboxContent
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
            #if os(iOS)
            .padding(.top, 8)
            #else
            .padding(.top, 20)
            #endif
            .background(LeadForgeTheme.appBackground)
            #if os(iOS)
            .navigationTitle("Lead Inbox")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { iosToolbar }
            .toolbar(removing: .sidebarToggle)
            .leadForgeNavigationChrome()
            #endif
            .sheet(isPresented: $showFilterSheet) {
                InboxFilterSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showHistorySheet) {
                SearchHistorySheet(viewModel: viewModel)
            }
    }

    private var inboxContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            ActiveFilterPillsRow(viewModel: viewModel)
            if viewModel.filteredLeads.isEmpty {
                emptyState
            } else {
                leadList
            }
        }
    }

    private var leadList: some View {
        ScrollViewReader { proxy in
            List(selection: $viewModel.selectedLeadID) {
                ForEach(viewModel.filteredLeads) { lead in
                    LeadCardView(
                        lead: lead,
                        isSelected: viewModel.selectedLeadID == lead.id
                    )
                    .tag(lead.id)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0))
                    .onTapGesture {
                        viewModel.selectedLeadID = lead.id
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .onChange(of: viewModel.selectedLeadID) { _, newValue in
                if let newValue {
                    withAnimation {
                        proxy.scrollTo(newValue, anchor: .center)
                    }
                }
            }
            .onChange(of: viewModel.sortOption) { _, _ in
                viewModel.store.ensureSelection()
            }
            .onChange(of: viewModel.filters) { _, _ in
                viewModel.store.ensureSelection()
            }
        }
    }

    #if os(iOS)
    @ToolbarContentBuilder
    private var iosToolbar: some ToolbarContent {
        if let columnVisibility, let showLeadFinder {
            ToolbarItem(placement: .topBarLeading) {
                IPadNavigationToolbar(
                    columnVisibility: columnVisibility,
                    showLeadFinder: showLeadFinder,
                    inboxIsVisible: true
                )
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Text("\(viewModel.filteredLeads.count) leads")
                .font(.subheadline)
                .foregroundStyle(LeadForgeTheme.mutedText)
        }
    }
    #endif

    @ViewBuilder
    private var header: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Lead Inbox")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(LeadForgeTheme.primaryText)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text("\(viewModel.filteredLeads.count) lead\(viewModel.filteredLeads.count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundStyle(LeadForgeTheme.mutedText)
                    .lineLimit(1)
            }
            inboxControlsRow
        }
        #else
        inboxControlsRow
        #endif
    }

    private var inboxControlsRow: some View {
        HStack(spacing: 10) {
            Text("Sort")
                .font(.subheadline)
                .foregroundStyle(LeadForgeTheme.mutedText)
                .lineLimit(1)
                .fixedSize()

            Picker("Sort", selection: $viewModel.sortOption) {
                ForEach(LeadSortOption.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                showFilterSheet = true
            } label: {
                Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                    .labelStyle(.iconOnly)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(
                        viewModel.filters.hasActiveInboxFilters
                            ? LeadForgeTheme.focusBorder
                            : LeadForgeTheme.bodyText
                    )
                    .frame(width: 32, height: 32)
                    .background(LeadForgeTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Filter leads")
            .accessibilityHint(
                viewModel.filters.hasActiveInboxFilters
                    ? "\(viewModel.filters.activeInboxFilterTokens.count) filters active"
                    : "No filters active"
            )

            Button {
                showHistorySheet = true
            } label: {
                Label("History", systemImage: "clock.arrow.circlepath")
                    .labelStyle(.iconOnly)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LeadForgeTheme.bodyText)
                    .frame(width: 32, height: 32)
                    .background(LeadForgeTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search history")
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(viewModel.usesAPI ? "No leads loaded" : "No leads match this view")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(LeadForgeTheme.primaryText)
            if viewModel.usesAPI && viewModel.lastError != nil {
                Text("Could not reach the LeadFinder API. Check your connection and try Refresh.")
                    .foregroundStyle(LeadForgeTheme.mutedText)
            } else {
                Text("Run a search or adjust filters to fill your lead inbox.")
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(LeadForgeTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
                )
        )
    }
}
