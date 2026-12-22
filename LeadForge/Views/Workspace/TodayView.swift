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
                List(viewModel.todayLeads, selection: $viewModel.selectedLeadID) { lead in
                    LeadCompactRow(lead: lead)
                        .tag(lead.id)
                        .overlay(alignment: .trailing) {
                            if let followUpDate = lead.followUpDate {
                                Text(followUpDate, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.trailing, 8)
                            }
                        }
                }
            }
        }
        .navigationTitle("Today")
    }
}
