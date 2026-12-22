import SwiftUI

struct OutreachTrackingView: View {
    let lead: Business
    @Bindable var viewModel: AppViewModel

    @State private var pipelineStatus: OutreachStatus = .new
    @State private var pipelineNextAction: NextAction = .callDecisionMaker
    @State private var pipelineFollowUpDate = Date()
    @State private var isLoadingLead = false
    @State private var isSyncingPipeline = false

    @State private var editingActionID: UUID?
    @State private var editActionType: OutreachActionType = .called
    @State private var editNotes = ""
    @State private var editOccurredAt = Date()
    @State private var actionPendingDelete: OutreachAction?

    private var sortedHistory: [OutreachAction] {
        lead.outreachHistory.sorted { $0.occurredAt > $1.occurredAt }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            pipelineControls
            fullTimeline
        }
        .onAppear { syncFromLead() }
        .onChange(of: lead.id) { _, _ in syncFromLead() }
        .onChange(of: lead.updatedAt) { _, _ in syncPipelineFromLead() }
        .confirmationDialog(
            "Delete this activity?",
            isPresented: Binding(
                get: { actionPendingDelete != nil },
                set: { if !$0 { actionPendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete Activity", role: .destructive) {
                if let action = actionPendingDelete {
                    viewModel.deleteOutreachAction(for: lead.id, actionID: action.apiActionId)
                    if editingActionID == action.id {
                        editingActionID = nil
                    }
                }
                actionPendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                actionPendingDelete = nil
            }
        } message: {
            Text("This removes the entry from the activity timeline. Contact status updates if no contact activities remain.")
        }
    }

    private var pipelineControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Pipeline")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)

            HStack(spacing: 8) {
                Picker("Status", selection: $pipelineStatus) {
                    ForEach(OutreachStatus.allCases) { status in
                        Text(status.rawValue).tag(status)
                    }
                }
                .labelsHidden()
                .onChange(of: pipelineStatus) { _, _ in savePipeline() }

                Picker("Next Action", selection: $pipelineNextAction) {
                    ForEach(NextAction.allCases) { action in
                        Text(action.rawValue).tag(action)
                    }
                }
                .labelsHidden()
                .onChange(of: pipelineNextAction) { _, _ in savePipeline() }
            }

            DatePicker(
                "Follow-Up",
                selection: $pipelineFollowUpDate,
                displayedComponents: .date
            )
            .onChange(of: pipelineFollowUpDate) { _, _ in savePipeline() }
        }
    }

    @ViewBuilder
    private var fullTimeline: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Full history")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)

            if sortedHistory.isEmpty {
                Text("No activity yet")
                    .font(.system(size: 12))
                    .foregroundStyle(LeadForgeTheme.mutedText)
            } else {
                ForEach(sortedHistory) { action in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(action.actionType.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                            Spacer()
                            Text(LeadFormatting.relativeTimestamp(action.occurredAt))
                                .font(.caption2)
                                .foregroundStyle(LeadForgeTheme.mutedText)
                        }
                        if !action.notes.isEmpty {
                            Text(action.notes)
                                .font(.system(size: 12))
                                .foregroundStyle(LeadForgeTheme.mutedText)
                        }
                        HStack(spacing: 12) {
                            Button(editingActionID == action.id ? "Done" : "Edit") {
                                toggleEditing(action)
                            }
                            .font(.caption.weight(.semibold))
                            .buttonStyle(.plain)
                            .foregroundStyle(LeadForgeTheme.selectedAccent)

                            Button("Delete", role: .destructive) {
                                actionPendingDelete = action
                            }
                            .font(.caption.weight(.semibold))
                            .buttonStyle(.plain)
                        }

                        if editingActionID == action.id {
                            editActionForm
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private var editActionForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Action", selection: $editActionType) {
                ForEach(OutreachActionType.allCases) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.menu)

            DatePicker("When", selection: $editOccurredAt, displayedComponents: [.date, .hourAndMinute])

            TextField("Notes", text: $editNotes, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(LeadForgeTextFieldStyle())

            HStack(spacing: 8) {
                Button("Save Changes") { saveEditedAction() }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Cancel") { editingActionID = nil }
                    .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(10)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
    }

    private func syncFromLead() {
        isLoadingLead = true
        isSyncingPipeline = true
        pipelineStatus = lead.outreachStatus
        pipelineNextAction = lead.nextAction ?? .callDecisionMaker
        pipelineFollowUpDate = lead.followUpDate
            ?? Calendar.current.date(byAdding: .day, value: 7, to: Date())
            ?? Date()
        editingActionID = nil
        isLoadingLead = false
        Task { @MainActor in
            isSyncingPipeline = false
        }
    }

    private func syncPipelineFromLead() {
        guard !isLoadingLead else { return }
        isSyncingPipeline = true
        pipelineStatus = lead.outreachStatus
        pipelineNextAction = lead.nextAction ?? .callDecisionMaker
        if let followUpDate = lead.followUpDate {
            pipelineFollowUpDate = followUpDate
        }
        Task { @MainActor in
            isSyncingPipeline = false
        }
    }

    private func savePipeline() {
        guard !isLoadingLead, !isSyncingPipeline else { return }
        guard pipelineHasChanges else { return }
        viewModel.updateOutreachState(
            for: lead.id,
            status: pipelineStatus,
            nextAction: pipelineNextAction,
            followUpDate: pipelineFollowUpDate
        )
    }

    private var pipelineHasChanges: Bool {
        let expectedFollowUp = lead.followUpDate
            ?? Calendar.current.date(byAdding: .day, value: 7, to: Date())
            ?? pipelineFollowUpDate

        return pipelineStatus != lead.outreachStatus
            || pipelineNextAction != (lead.nextAction ?? .callDecisionMaker)
            || !Calendar.current.isDate(pipelineFollowUpDate, inSameDayAs: expectedFollowUp)
    }

    private func toggleEditing(_ action: OutreachAction) {
        if editingActionID == action.id {
            editingActionID = nil
        } else {
            editingActionID = action.id
            editActionType = action.actionType
            editNotes = action.notes
            editOccurredAt = action.occurredAt
        }
    }

    private func saveEditedAction() {
        guard let editingID = editingActionID,
              let action = lead.outreachHistory.first(where: { $0.id == editingID }),
              !action.apiActionId.isEmpty else { return }
        viewModel.updateOutreachAction(
            for: lead.id,
            actionID: action.apiActionId,
            actionType: editActionType,
            notes: editNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            occurredAt: editOccurredAt
        )
        editingActionID = nil
    }
}
