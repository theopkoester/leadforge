import SwiftUI

struct OutcomeFollowUpSheet: View {
    @Bindable var viewModel: AppViewModel
    let followUp: PendingOutcomeFollowUp

    @State private var email = ""
    @State private var contactName = ""
    @State private var dueDate = Date()
    @State private var useCalendar = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var reminderFailed = false

    var body: some View {
        NavigationStack {
            Form {
                if let lead {
                    switch followUp.kind {
                    case .interestedPreview:
                        interestedForm(lead)
                    case .requestedCallback:
                        callbackForm(lead)
                    }
                } else {
                    Text("Lead is no longer available.")
                }

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(LeadForgeTheme.dangerButton)
                }
            }
            .navigationTitle(followUp.kind == .interestedPreview ? "Confirm email" : "Schedule callback")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Later") {
                        viewModel.pendingFollowUp = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(confirmTitle) {
                        Task { await confirm() }
                    }
                    .disabled(isSaving || lead == nil)
                }
            }
            .onAppear {
                email = lead?.email ?? ""
                contactName = lead?.contactName ?? ""
                reminderFailed = followUp.reminderFailed
                dueDate = Date()
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 320)
        #endif
    }

    private var lead: Business? {
        viewModel.store.leads.first { $0.id == followUp.leadID }
            ?? viewModel.store.archivedLeads.first { $0.id == followUp.leadID }
    }

    private var confirmTitle: String {
        if reminderFailed { return "Retry Reminder" }
        if followUp.kind == .interestedPreview {
            return followUp.outreachAlreadySaved ? "Save and Remind" : "Save Interested"
        }
        return "Schedule"
    }

    @ViewBuilder
    private func interestedForm(_ lead: Business) -> some View {
        Section("Website preview follow-up") {
            Text(followUp.outreachAlreadySaved
                 ? "\(lead.name) is qualified and leaves the cold-call queue. Confirm an email before creating the reminder. LeadForge will not send email or generate a preview."
                 : "Confirm an email before saving Interested. \(lead.name) then leaves the cold-call queue. LeadForge will not send email or generate a preview.")
                .font(.callout)
                .foregroundStyle(.secondary)
            TextField("Confirmed email", text: $email)
            TextField("Contact name (optional)", text: $contactName)
            DatePicker("Reminder due", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
        }
        if reminderFailed {
            Section {
                Text("The Interested outcome is saved. Retry the reminder without logging another outreach record.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func callbackForm(_ lead: Business) -> some View {
        Section("Requested callback") {
            Text("Schedule \(lead.name) in Reminders or Calendar. The lead stays out of the routine queue while the callback is pending.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Picker("Schedule with", selection: $useCalendar) {
                Text("Reminders").tag(false)
                Text("Calendar").tag(true)
            }
            .pickerStyle(.segmented)
            DatePicker("When", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
        }
    }

    private func confirm() async {
        guard let lead else { return }
        isSaving = true
        defer { isSaving = false }
        errorMessage = nil
        do {
            switch followUp.kind {
            case .interestedPreview:
                try await viewModel.completeInterestedFollowUp(
                    leadID: lead.id,
                    email: email,
                    contactName: contactName
                )
                let reminderLead = viewModel.store.leads.first { $0.id == lead.id } ?? lead
                do {
                    try await viewModel.createPreviewReminder(
                        for: reminderLead,
                        email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                        contactName: contactName,
                        dueDate: dueDate
                    )
                    viewModel.pendingFollowUp = nil
                    viewModel.markDialerFollowUpComplete()
                    finishDialerIfNeeded()
                } catch {
                    reminderFailed = true
                    errorMessage = error.localizedDescription
                    viewModel.pendingFollowUp = PendingOutcomeFollowUp(
                        leadID: lead.id,
                        kind: .interestedPreview,
                        outreachAlreadySaved: true,
                        reminderFailed: true,
                        outcomeID: followUp.outcomeID,
                        extraNotes: followUp.extraNotes,
                        occurredAt: followUp.occurredAt
                    )
                }
            case .requestedCallback:
                try await viewModel.completeCallbackFollowUp(
                    leadID: lead.id,
                    dueDate: dueDate,
                    useCalendar: useCalendar
                )
                viewModel.pendingFollowUp = nil
                viewModel.markDialerFollowUpComplete()
                finishDialerIfNeeded()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func finishDialerIfNeeded() {
        guard viewModel.destination == .powerDialer else { return }
        if viewModel.callQueueSettings.automaticAdvancement {
            viewModel.advanceDialer(requireSaved: true)
        }
    }
}
