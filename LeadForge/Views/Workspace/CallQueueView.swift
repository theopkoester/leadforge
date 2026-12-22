import SwiftUI

struct CallQueueView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        Group {
            if viewModel.callQueueLeads.isEmpty {
                ContentUnavailableView(
                    "Call queue is empty",
                    systemImage: "phone",
                    description: Text("Uncontacted leads with a phone number appear here. A saved backend queue is not available yet.")
                )
            } else {
                List(viewModel.callQueueLeads, selection: $viewModel.selectedLeadID) { lead in
                    HStack {
                        LeadCompactRow(lead: lead)
                        Spacer()
                        Button("Call") {
                            viewModel.selectedLeadID = lead.id
                            Task { _ = await PlatformPhone.placeCall(to: lead.phone ?? "") }
                        }
                        .disabled((lead.phone ?? "").isEmpty)
                    }
                    .tag(lead.id)
                }
            }
        }
        .navigationTitle("Call Queue")
    }
}
