import SwiftUI

struct LeadInboxView: View {
    @Bindable var viewModel: AppViewModel
    @State private var showFilterSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            inboxToolbar
            ActiveFilterPillsRow(viewModel: viewModel)
                .padding(.horizontal, 12)
                .padding(.vertical, viewModel.filters.hasActiveInboxFilters ? 8 : 0)
            if viewModel.filteredLeads.isEmpty {
                emptyState
            } else {
                leadTable
            }
        }
        .navigationTitle("Lead Inbox")
        .sheet(isPresented: $showFilterSheet) {
            InboxFilterSheet(viewModel: viewModel)
        }
        .toolbar { inboxCommands }
    }

    private var inboxToolbar: some View {
        HStack(spacing: 10) {
            TextField("Filter by name", text: $viewModel.filters.searchText)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 240)

            Picker("Sort", selection: $viewModel.sortOption) {
                ForEach(LeadSortOption.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .frame(maxWidth: 220)

            Spacer()

            Text("\(viewModel.filteredLeads.count) lead\(viewModel.filteredLeads.count == 1 ? "" : "s")")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()

            if viewModel.selectedLeadIDs.count > 1 {
                Text("\(viewModel.selectedLeadIDs.count) selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    @ToolbarContentBuilder
    private var inboxCommands: some ToolbarContent {
        ToolbarItemGroup {
            Button {
                showFilterSheet = true
            } label: {
                Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
            }
            .platformHelp("Filter leads")

            Button {
                Task { await viewModel.refreshLeads() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .disabled(viewModel.isLoading || viewModel.isSearching)

            if let lead = viewModel.selectedLead, viewModel.destination == .inbox {
                Button {
                    Task { _ = await PlatformPhone.placeCall(to: lead.phone ?? "") }
                } label: {
                    Label("Call", systemImage: "phone")
                }
                .disabled((lead.phone ?? "").isEmpty)

                Button {
                    viewModel.archiveLead(lead.id)
                } label: {
                    Label("Archive", systemImage: "archivebox")
                }
            }
        }
    }

    @ViewBuilder
    private var leadTable: some View {
        #if os(macOS)
        Table(viewModel.filteredLeads, selection: $viewModel.selectedLeadIDs) {
            TableColumn("Name") { lead in
                Text(lead.name)
                    .fontWeight(.medium)
            }
            .width(min: 140, ideal: 200)

            TableColumn("Category") { lead in
                Text(lead.searchKeyword ?? "—")
            }
            .width(min: 80, ideal: 110)

            TableColumn("Priority") { lead in
                Text(lead.priorityScore.rawValue)
            }
            .width(min: 70, ideal: 90)

            TableColumn("Website") { lead in
                Text(lead.websiteType.displayLabel)
            }
            .width(min: 90, ideal: 120)

            TableColumn("Score") { lead in
                Text("\(lead.websiteQualityScore)")
                    .monospacedDigit()
            }
            .width(min: 50, ideal: 60)

            TableColumn("Status") { lead in
                Text(lead.outreachStatus.rawValue)
            }
            .width(min: 90, ideal: 130)

            TableColumn("Phone") { lead in
                Text(lead.phone ?? "—")
            }
            .width(min: 100, ideal: 130)

            TableColumn("Location") { lead in
                Text([lead.city, lead.state].compactMap { $0 }.joined(separator: ", "))
            }
            .width(min: 90, ideal: 120)
        }
        .tableStyle(.inset)
        .onChange(of: viewModel.selectedLeadIDs) { _, ids in
            if let first = ids.first, ids.count == 1 || viewModel.selectedLeadID == nil || !ids.contains(viewModel.selectedLeadID ?? "") {
                viewModel.selectedLeadID = first
            } else if ids.isEmpty {
                viewModel.selectedLeadID = viewModel.filteredLeads.first?.id
            } else if let selected = viewModel.selectedLeadID, ids.contains(selected) {
                viewModel.selectedLeadID = selected
            }
        }
        #else
        List(viewModel.filteredLeads, selection: $viewModel.selectedLeadID) { lead in
            LeadCompactRow(lead: lead)
                .tag(lead.id)
        }
        .listStyle(.plain)
        #endif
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

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(lead.name)
                    .font(.headline)
                Spacer()
                Text(lead.priorityScore.rawValue)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(LeadFormatting.leadMeta(lead))
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                if let category = lead.searchKeyword, !category.isEmpty {
                    Text(category)
                }
                Text(lead.websiteType.displayLabel)
                Text("\(lead.websiteQualityScore)/100")
                Text(lead.outreachStatus.rawValue)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
