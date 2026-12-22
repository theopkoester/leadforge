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

    @State private var showLogSheet = false
    @State private var sheetActionType: OutreachActionType = .called
    @State private var sheetNotes = ""
    @State private var sheetOccurredAt = Date()
    @FocusState private var sheetNotesFocused: Bool

    @State private var actionPendingDelete: OutreachAction?
    @State private var showLoggedConfirmation = false
    @State private var lastLoggedActionLabel = ""

    private var sortedHistory: [OutreachAction] {
        lead.outreachHistory.sorted { $0.occurredAt > $1.occurredAt }
    }

    var body: some View {
        SectionCard(title: "Outreach Tracking") {
            statusSummary
            pipelineControls
            quickLogSection
            activityTimeline
        }
        .onAppear { syncFromLead() }
        .onChange(of: lead.id) { _, _ in syncFromLead() }
        .onChange(of: lead.updatedAt) { _, _ in syncPipelineFromLead() }
        .onChange(of: lead.outreachHistory.count) { _, _ in
            if editingActionID != nil,
               !lead.outreachHistory.contains(where: { $0.id == editingActionID }) {
                editingActionID = nil
            }
        }
        .sheet(isPresented: $showLogSheet) {
            logActionSheet
                .onAppear {
                    sheetNotesFocused = true
                }
        }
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
        .overlay(alignment: .top) {
            if showLoggedConfirmation {
                loggedToast
            }
        }
    }

    // MARK: - Status Summary

    private var statusSummary: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                BadgeView(text: pipelineStatus.rawValue, variant: pipelineStatus.badgeVariant)
                if lead.contacted {
                    Label("Contacted", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(LeadForgeTheme.badgeForeground(.success))
                }
                Spacer()
                Text("\(lead.outreachHistory.count) activit\(lead.outreachHistory.count == 1 ? "y" : "ies")")
                    .font(.caption)
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }

            HStack(alignment: .top, spacing: 16) {
                summaryItem(
                    title: "Next Step",
                    value: pipelineNextAction.rawValue,
                    icon: "arrow.turn.down.right"
                )
                summaryItem(
                    title: "Follow-Up",
                    value: LeadFormatting.followUpLabel(pipelineFollowUpDate),
                    icon: "calendar",
                    valueColor: LeadFormatting.isFollowUpOverdue(pipelineFollowUpDate)
                        ? LeadForgeTheme.badgeForeground(.danger)
                        : LeadForgeTheme.bodyText
                )
            }
        }
        .padding(14)
        .background(LeadForgeTheme.appBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
        )
    }

    private func summaryItem(
        title: String,
        value: String,
        icon: String,
        valueColor: Color = LeadForgeTheme.bodyText
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(valueColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Pipeline

    private var pipelineControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pipeline")
                .font(.caption.weight(.semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
                .textCase(.uppercase)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { pipelineFields }
                VStack(spacing: 10) { pipelineFields }
            }
        }
    }

    @ViewBuilder
    private var pipelineFields: some View {
        pipelineField(title: "Status") {
            Picker("Status", selection: $pipelineStatus) {
                ForEach(OutreachStatus.allCases) { status in
                    Text(status.rawValue).tag(status)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .onChange(of: pipelineStatus) { _, _ in savePipeline() }
        }

        pipelineField(title: "Next Action") {
            Picker("Next Action", selection: $pipelineNextAction) {
                ForEach(NextAction.allCases) { action in
                    Text(action.rawValue).tag(action)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .onChange(of: pipelineNextAction) { _, _ in savePipeline() }
        }

        pipelineField(title: "Follow-Up") {
            DatePicker(
                "Follow-Up",
                selection: $pipelineFollowUpDate,
                displayedComponents: .date
            )
            .labelsHidden()
            .onChange(of: pipelineFollowUpDate) { _, _ in savePipeline() }
        }
    }

    private func pipelineField<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(LeadForgeTheme.inputBackground)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
                )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Quick Log

    private var quickLogSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Log Activity")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(LeadForgeTheme.fieldLabel)
                    .textCase(.uppercase)
                Spacer()
                Button("Log with details…") {
                    presentLogSheet(for: .called)
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.plain)
                .foregroundStyle(LeadForgeTheme.focusBorder)
            }

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 88, maximum: 120), spacing: 8)],
                spacing: 8
            ) {
                ForEach(OutreachActionType.quickLogActions) { action in
                    QuickLogButton(action: action) {
                        presentLogSheet(for: action)
                    }
                }
            }
        }
    }

    // MARK: - Timeline

    @ViewBuilder
    private var activityTimeline: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Activity Timeline")
                .font(.caption.weight(.semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
                .textCase(.uppercase)

            if sortedHistory.isEmpty {
                emptyTimeline
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(sortedHistory.enumerated()), id: \.element.id) { index, action in
                        timelineRow(action, isLast: index == sortedHistory.count - 1)
                    }
                }
            }
        }
    }

    private var emptyTimeline: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("No activity yet")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(LeadForgeTheme.bodyText)
            Text("Use the buttons above to log calls, emails, and follow-ups with notes.")
                .font(.subheadline)
                .foregroundStyle(LeadForgeTheme.mutedText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(LeadForgeTheme.appBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func timelineRow(_ action: OutreachAction, isLast: Bool) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                timelineMarker(for: action, isLast: isLast)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(action.actionType.rawValue)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(LeadForgeTheme.bodyText)
                        Spacer(minLength: 8)
                        Text(LeadFormatting.relativeTimestamp(action.occurredAt))
                            .font(.caption)
                            .foregroundStyle(LeadForgeTheme.mutedText)
                            .platformHelp(LeadFormatting.formattedTimestamp(action.occurredAt))
                    }

                    if !action.notes.isEmpty {
                        Text(action.notes)
                            .font(.subheadline)
                            .foregroundStyle(LeadForgeTheme.mutedText)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("No notes")
                            .font(.subheadline)
                            .foregroundStyle(LeadForgeTheme.sectionTitle)
                            .italic()
                    }

                    HStack(spacing: 12) {
                        Button(editingActionID == action.id ? "Done" : "Edit") {
                            toggleEditing(action)
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.plain)
                        .foregroundStyle(LeadForgeTheme.focusBorder)

                        Button("Delete", role: .destructive) {
                            actionPendingDelete = action
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(12)
            .contentShape(Rectangle())
            .onTapGesture {
                if editingActionID != action.id {
                    beginEditing(action)
                }
            }

            if editingActionID == action.id {
                editActionForm
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
            }

            if !isLast {
                Divider()
                    .overlay(LeadForgeTheme.cardBorder)
                    .padding(.leading, 34)
            }
        }
        .background(LeadForgeTheme.appBackground)
    }

    private func timelineMarker(for action: OutreachAction, isLast: Bool) -> some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(action.actionType.accentColor.opacity(0.18))
                    .frame(width: 30, height: 30)
                Image(systemName: action.actionType.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(action.actionType.accentColor)
            }
            if !isLast {
                Rectangle()
                    .fill(LeadForgeTheme.cardBorder)
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
                    .padding(.vertical, 4)
            }
        }
        .frame(width: 30)
    }

    private var editActionForm: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Action", selection: $editActionType) {
                ForEach(OutreachActionType.allCases) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.menu)

            DatePicker("When", selection: $editOccurredAt, displayedComponents: [.date, .hourAndMinute])

            TextField("Notes", text: $editNotes, axis: .vertical)
                .lineLimit(2...5)
                .textFieldStyle(LeadForgeTextFieldStyle())

            HStack(spacing: 8) {
                Button("Save Changes") {
                    saveEditedAction()
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Cancel") {
                    editingActionID = nil
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(12)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(LeadForgeTheme.focusBorder.opacity(0.5), lineWidth: 1)
        )
    }

    // MARK: - Log Sheet

    private var logActionSheet: some View {
        NavigationStack {
            Form {
                Section("Action") {
                    Picker("Type", selection: $sheetActionType) {
                        ForEach(OutreachActionType.allCases) { type in
                            Label(type.rawValue, systemImage: type.systemImage).tag(type)
                        }
                    }
                }

                Section("When") {
                    DatePicker("Date & Time", selection: $sheetOccurredAt, displayedComponents: [.date, .hourAndMinute])
                }

                Section("Notes") {
                    TextField("What happened?", text: $sheetNotes, axis: .vertical)
                        .lineLimit(3...6)
                        .focused($sheetNotesFocused)
                }
            }
            .navigationTitle("Log Activity")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showLogSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Log") {
                        logFromSheet()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 320)
        #endif
    }

    private var loggedToast: some View {
        Text("Logged \(lastLoggedActionLabel)")
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .padding(.top, 4)
            .transition(.move(edge: .top).combined(with: .opacity))
    }

    // MARK: - Actions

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
        deferPipelineSync()
    }

    private func syncPipelineFromLead() {
        guard !isLoadingLead else { return }
        isSyncingPipeline = true
        pipelineStatus = lead.outreachStatus
        pipelineNextAction = lead.nextAction ?? .callDecisionMaker
        if let followUpDate = lead.followUpDate {
            pipelineFollowUpDate = followUpDate
        }
        deferPipelineSync()
    }

    private func deferPipelineSync() {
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

    private func presentLogSheet(for action: OutreachActionType) {
        sheetActionType = action
        sheetNotes = ""
        sheetOccurredAt = Date()
        showLogSheet = true
    }

    private func logFromSheet() {
        viewModel.logOutreachAction(
            for: lead.id,
            actionType: sheetActionType,
            notes: sheetNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            occurredAt: sheetOccurredAt
        )
        showLogSheet = false
        showConfirmation(for: sheetActionType.rawValue)
    }

    private func showConfirmation(for label: String) {
        lastLoggedActionLabel = label
        withAnimation {
            showLoggedConfirmation = true
        }
        Task {
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation {
                showLoggedConfirmation = false
            }
        }
    }

    private func toggleEditing(_ action: OutreachAction) {
        if editingActionID == action.id {
            editingActionID = nil
        } else {
            beginEditing(action)
        }
    }

    private func beginEditing(_ action: OutreachAction) {
        editingActionID = action.id
        editActionType = action.actionType
        editNotes = action.notes
        editOccurredAt = action.occurredAt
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

// MARK: - Quick Log Button

private struct QuickLogButton: View {
    let action: OutreachActionType
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                Image(systemName: action.systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(action.accentColor)
                    .frame(width: 34, height: 34)
                    .background(action.accentColor.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 9))

                Text(shortLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(LeadForgeTheme.bodyText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(LeadForgeTheme.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .platformHelp("Log \(action.rawValue) with notes.")
    }

    private var shortLabel: String {
        switch action {
        case .followUpScheduled: return "Follow-Up"
        default: return action.rawValue
        }
    }
}
