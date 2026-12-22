import SwiftUI

struct SalesPipelineView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(OutreachStatus.allCases) { status in
                    pipelineSection(status)
                }
            }
            .padding(12)
        }
        .background(LeadForgeTheme.listBackground)
        .navigationTitle("Sales Pipeline")
    }

    private func pipelineSection(_ status: OutreachStatus) -> some View {
        let leads = viewModel.leads(for: status)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                CompactStatusChip(text: status.rawValue, variant: status.badgeVariant)
                Spacer()
                Text("\(leads.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }
            if leads.isEmpty {
                Text("No leads")
                    .font(.caption)
                    .foregroundStyle(LeadForgeTheme.mutedText)
            } else {
                ForEach(leads) { lead in
                    Button {
                        viewModel.selectedLeadID = lead.id
                    } label: {
                        LeadCompactRow(lead: lead)
                            .padding(8)
                            .background(
                                viewModel.selectedLeadID == lead.id
                                    ? LeadForgeTheme.selectedRowFill.opacity(0.16)
                                    : LeadForgeTheme.cardBackground
                            )
                            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        ForEach(OutreachStatus.allCases) { next in
                            Button("Move to \(next.rawValue)") {
                                viewModel.updateOutreachState(
                                    for: lead.id,
                                    status: next,
                                    nextAction: lead.nextAction,
                                    followUpDate: lead.followUpDate
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
