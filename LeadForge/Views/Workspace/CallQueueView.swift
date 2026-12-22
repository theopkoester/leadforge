import SwiftUI

struct CallQueueView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            categoryPicker
            if currentLeads.isEmpty {
                ContentUnavailableView(
                    "No leads in \(viewModel.selectedQueueCategory.rawValue)",
                    systemImage: "phone",
                    description: Text(emptyDescription)
                )
            } else {
                LeadSelectableList(
                    leads: currentLeads,
                    selectedLeadID: $viewModel.selectedLeadID
                ) { lead in
                    VStack(alignment: .leading, spacing: 6) {
                        LeadCompactRow(lead: lead)
                        queueMeta(lead)
                    }
                }
            }
        }
        .background(LeadForgeTheme.listBackground)
        .navigationTitle("Call Queue")
        .task {
            if viewModel.usesCallQueueAPI {
                try? await viewModel.refreshCallQueues()
            }
        }
        .sheet(item: $viewModel.pendingFollowUp) { followUp in
            OutcomeFollowUpSheet(viewModel: viewModel, followUp: followUp)
        }
    }

    private var currentLeads: [Business] {
        if viewModel.selectedQueueCategory == .readyToCall {
            return viewModel.callQueueLeads
        }
        return viewModel.leads(in: viewModel.selectedQueueCategory)
    }

    private var emptyDescription: String {
        switch viewModel.selectedQueueCategory {
        case .readyToCall:
            return "Never contacted leads and retries that are eligible now appear here."
        case .coolingDown:
            return "Leads waiting out the no-answer or voicemail interval appear here with the next eligible time."
        case .scheduledCallbacks:
            return "Requested callbacks stay here until they are due or completed."
        case .requiresReview:
            return "Invalid phones and leads that hit the unanswered-attempt limit appear here."
        default:
            return "Matching leads appear here."
        }
    }

    private var header: some View {
        HStack {
            Text("Automatic call queue")
                .font(.caption)
                .foregroundStyle(LeadForgeTheme.mutedText)
            Spacer()
            Button("Start Dialer") {
                viewModel.startDialerSession()
                viewModel.destination = .powerDialer
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(viewModel.callQueueLeads.isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(CallQueueCategory.allCases) { category in
                    Button {
                        viewModel.selectedQueueCategory = category
                    } label: {
                        Text("\(category.rawValue) \(viewModel.leads(in: category).count)")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                viewModel.selectedQueueCategory == category
                                    ? LeadForgeTheme.selectedRowFill
                                    : LeadForgeTheme.cardBackground
                            )
                            .foregroundStyle(
                                viewModel.selectedQueueCategory == category
                                    ? Color.white
                                    : LeadForgeTheme.bodyText
                            )
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
    }

    @ViewBuilder
    private func queueMeta(_ lead: Business) -> some View {
        let eligibility = viewModel.eligibility(for: lead)
        if viewModel.selectedQueueCategory == .coolingDown, let next = eligibility.nextEligibleCallAt {
            HStack {
                Text("Eligible \(LeadFormatting.formattedTimestamp(next))")
                    .font(.system(size: 11))
                    .foregroundStyle(LeadForgeTheme.mutedText)
                Spacer()
                Button("Call early") {
                    viewModel.allowEarlyCall(for: lead.id)
                    viewModel.startDialerSession()
                    viewModel.selectDialerLead(lead.id)
                    viewModel.destination = .powerDialer
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        } else if let reason = eligibility.exclusionReason {
            Text(reason)
                .font(.system(size: 11))
                .foregroundStyle(LeadForgeTheme.mutedText)
        }
    }
}
