import SwiftUI

struct TodayView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        Group {
            if viewModel.todayLeads.isEmpty {
                ContentUnavailableView(
                    "Nothing due today",
                    systemImage: "sun.max",
                    description: Text("Follow-ups and high-priority uncontacted leads will appear here.")
                )
            } else {
                LeadSelectableList(
                    leads: viewModel.todayLeads,
                    selectedLeadID: $viewModel.selectedLeadID
                ) { lead in
                    LeadCompactRow(lead: lead)
                }
            }
        }
        .background(LeadForgeTheme.listBackground)
        .navigationTitle("Today")
    }
}
