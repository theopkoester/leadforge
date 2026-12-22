import SwiftUI

struct ArchivedLeadsView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        Group {
            if viewModel.archivedLeads.isEmpty {
                ContentUnavailableView(
                    "No archived leads",
                    systemImage: "archivebox",
                    description: Text("Archived businesses stay hidden from the inbox, including future searches.")
                )
            } else {
                LeadSelectableList(
                    leads: viewModel.archivedLeads,
                    selectedLeadID: $viewModel.selectedLeadID
                ) { lead in
                    HStack {
                        LeadCompactRow(lead: lead)
                        Button("Restore") {
                            viewModel.unarchiveLead(lead.id)
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }
            }
        }
        .background(LeadForgeTheme.listBackground)
        .navigationTitle("Archived")
        .toolbar {
            ToolbarItem {
                Button("Refresh") {
                    Task { await viewModel.refreshArchivedLeads() }
                }
            }
        }
        .task {
            await viewModel.refreshArchivedLeads()
        }
    }
}
