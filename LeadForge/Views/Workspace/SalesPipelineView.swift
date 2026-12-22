import SwiftUI

struct SalesPipelineView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(OutreachStatus.allCases) { status in
                    pipelineColumn(status)
                }
            }
            .padding(12)
        }
        .navigationTitle("Sales Pipeline")
    }

    private func pipelineColumn(_ status: OutreachStatus) -> some View {
        let leads = viewModel.leads(for: status)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(status.rawValue)
                    .font(.headline)
                Spacer()
                Text("\(leads.count)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            if leads.isEmpty {
                Text("No leads")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(leads) { lead in
                    Button {
                        viewModel.selectedLeadID = lead.id
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(lead.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(lead.priorityScore.rawValue)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(viewModel.selectedLeadID == lead.id ? Color.accentColor.opacity(0.12) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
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
            Spacer(minLength: 0)
        }
        .frame(width: 220, alignment: .topLeading)
        .padding(10)
        .background(.background)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }
}
