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
                List(viewModel.archivedLeads, selection: $viewModel.selectedLeadID) { lead in
                    HStack {
                        LeadCompactRow(lead: lead)
                        Spacer()
                        Button("Restore") {
                            viewModel.unarchiveLead(lead.id)
                        }
                    }
                    .tag(lead.id)
                }
            }
        }
        .navigationTitle("Archived Leads")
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
