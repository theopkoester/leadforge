import SwiftUI

struct LeadWorkspaceView: View {
    @Bindable var viewModel: AppViewModel
    var columnVisibility: Binding<NavigationSplitViewVisibility>? = nil
    var showLeadFinder: Binding<Bool>? = nil

    @State private var notesText = ""
    @State private var notesSaveTask: Task<Void, Never>?
    @State private var notesExpanded = false
    @State private var showArchiveConfirmation = false
    @State private var bannerMessage: String?
    @State private var bannerTask: Task<Void, Never>?
    @State private var isLoadingLead = false
    @State private var phoneText = ""
    @State private var emailText = ""
    @State private var contactNameText = ""
    @State private var isSavingContact = false

    var body: some View {
        Group {
            if let lead = viewModel.selectedLead {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        headerSection(lead)
                        contactSection(lead)
                        opportunitySection(lead)
                        eligibilitySection(lead)
                        notesSection(lead)
                        activitySection(lead)
                        followUpSection(lead)
                    }
                    .frame(maxWidth: LeadForgeTheme.workspaceMaxWidth, alignment: .leading)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(LeadForgeTheme.panelBackground)
                .scrollContentBackground(.hidden)
                .navigationTitle("")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                .leadForgeNavigationChrome(background: LeadForgeTheme.panelBackground)
                #endif
                .overlay(alignment: .top) {
                    if let bannerMessage {
                        Text(bannerMessage)
                            .font(.caption.weight(.semibold))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .padding(.top, 8)
                            .padding(.horizontal, 16)
                    }
                }
                .onAppear { loadLead(lead) }
                .onChange(of: viewModel.selectedLeadID) { _, _ in
                    if let lead = viewModel.selectedLead {
                        loadLead(lead)
                    }
                }
                .confirmationDialog(
                    "Archive this business and remove it from the lead inbox?",
                    isPresented: $showArchiveConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Archive Business", role: .destructive) {
                        viewModel.archiveLead(lead.id)
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("It will stay hidden if the same business appears in a future search.")
                }
            } else {
                ContentUnavailableView(
                    "Select a lead",
                    systemImage: "person.crop.rectangle",
                    description: Text("Choose a lead to research contact details, website quality, and outreach history.")
                )
                #if os(iOS)
                .navigationTitle("Lead Profile")
                .navigationBarTitleDisplayMode(.inline)
                .leadForgeNavigationChrome(background: LeadForgeTheme.panelBackground)
                #endif
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LeadForgeTheme.panelBackground)
        #if os(iOS)
        .toolbar {
            if columnVisibility?.wrappedValue == .detailOnly,
               let columnVisibility, let showLeadFinder {
                ToolbarItem(placement: .topBarLeading) {
                    IPadNavigationToolbar(
                        columnVisibility: columnVisibility,
                        showLeadFinder: showLeadFinder,
                        inboxIsVisible: false
                    )
                }
            }
        }
        .toolbar(removing: .sidebarToggle)
        #endif
    }

    private func headerSection(_ lead: Business) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(lead.name)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(LeadForgeTheme.primaryText)
                    Text(LeadFormatting.categoryLocation(lead))
                        .font(.system(size: 13))
                        .foregroundStyle(LeadForgeTheme.mutedText)
                }
                Spacer(minLength: 8)
                Menu {
                    if LeadFormatting.storedWebsiteURL(for: lead) != nil {
                        Button("Open website") { openWebsite(lead) }
                    }
                    if LeadFormatting.storedMapsURL(for: lead) != nil {
                        Button("Open Google Business Profile") { openMaps(lead) }
                    }
                    Divider()
                    if lead.archived {
                        Button("Restore") { viewModel.unarchiveLead(lead.id) }
                    } else {
                        Button("Archive", role: .destructive) { showArchiveConfirmation = true }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(LeadForgeTheme.mutedText)
                }
                .menuStyle(.borderlessButton)
            }

            HStack(spacing: 8) {
                CompactStatusChip(
                    text: lead.websiteType.displayLabel,
                    variant: LeadFormatting.websiteBadgeVariant(lead)
                )
                CompactStatusChip(
                    text: lead.outreachStatus.rawValue,
                    variant: lead.outreachStatus.badgeVariant
                )
                CompactStatusChip(
                    text: LeadFormatting.priorityBadgeText(lead),
                    variant: lead.priorityScore.badgeVariant
                )
            }

            Button("Add to Power Dialer") {
                if !viewModel.selectedLeadIDs.contains(lead.id) {
                    viewModel.toggleInboxLeadSelection(lead.id)
                }
                viewModel.addSelectedLeadsToDialerSession()
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    private func contactSection(_ lead: Business) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Business information")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)

            labeledCopy("Phone", phoneText.isEmpty ? "No phone on file" : phoneText) {
                copyValue(phoneText, label: "Phone")
            }
            labeledCopy("Email", emailText.isEmpty ? "No email on file" : emailText) {
                copyValue(emailText, label: "Email")
            }
            labeled("Address", lead.address ?? "—")
            HStack(alignment: .top) {
                labeled(
                    "Website",
                    lead.displayWebsite.isEmpty
                        ? (lead.websiteType == .unverified ? "Unverified" : "No website on file")
                        : lead.displayWebsite
                )
                Spacer()
                if LeadFormatting.storedWebsiteURL(for: lead) != nil {
                    Button("Website") { openWebsite(lead) }
                        .buttonStyle(SecondaryButtonStyle())
                } else {
                    Text(lead.websiteType == .unverified ? "Unverified" : "No Website")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(LeadForgeTheme.mutedText)
                }
                Button("Copy") { copyValue(lead.displayWebsite, label: "Website") }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(lead.displayWebsite.isEmpty)
            }
            HStack(alignment: .top) {
                labeled(
                    "Google Business Profile",
                    LeadFormatting.storedMapsURL(for: lead) == nil ? "No Google profile on file" : "Stored profile available"
                )
                Spacer()
                Button("Google Business Profile") { openMaps(lead) }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(LeadFormatting.storedMapsURL(for: lead) == nil)
            }

            if viewModel.usesCallQueueAPI {
                TextField("Phone", text: $phoneText)
                    .textFieldStyle(LeadForgeTextFieldStyle())
                TextField("Email", text: $emailText)
                    .textFieldStyle(LeadForgeTextFieldStyle())
                TextField("Contact name", text: $contactNameText)
                    .textFieldStyle(LeadForgeTextFieldStyle())
                Button("Save contact") {
                    Task { await saveContact(for: lead) }
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(isSavingContact)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusMedium))
    }

    private func opportunitySection(_ lead: Business) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Website analysis")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            Text("Website score: \(lead.websiteQualityScore)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.bodyText)
            Text(LeadFormatting.websiteSummary(lead))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LeadForgeTheme.bodyText)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(lead.auditNoteItems(), id: \.self) { note in
                Text(note)
                    .font(.system(size: 12))
                    .foregroundStyle(LeadForgeTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusMedium))
    }

    private func eligibilitySection(_ lead: Business) -> some View {
        let eligibility = viewModel.eligibility(for: lead)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Outreach overview")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            HStack(alignment: .top, spacing: 16) {
                labeled("Attempts", "\(eligibility.attemptCount)")
                labeled("Last contact", lastContactLabel(lead))
            }
            HStack(alignment: .top, spacing: 16) {
                labeled("Latest outcome", eligibility.lastOutcome?.rawValue ?? "None")
                labeled(
                    "Next eligible",
                    eligibility.nextEligibleCallAt.map(LeadFormatting.formattedTimestamp) ?? "Now"
                )
            }
            labeled("Eligibility", eligibility.category?.rawValue ?? (eligibility.exclusionReason ?? "Not in the call queue"))
            HStack {
                Text("Pipeline status")
                    .font(.system(size: 12))
                    .foregroundStyle(LeadForgeTheme.fieldLabel)
                Picker("Pipeline status", selection: pipelineBinding(for: lead)) {
                    ForEach(OutreachStatus.allCases) { status in
                        Text(status.rawValue).tag(status)
                    }
                }
                .labelsHidden()
            }
            HStack {
                Text("Priority")
                    .font(.system(size: 12))
                    .foregroundStyle(LeadForgeTheme.fieldLabel)
                Picker("Priority", selection: priorityBinding(for: lead)) {
                    ForEach([Priority.high, .medium, .low], id: \.self) { priority in
                        Text(priority.rawValue).tag(priority)
                    }
                }
                .labelsHidden()
            }
            if let reason = eligibility.exclusionReason {
                Text(reason)
                    .font(.system(size: 12))
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }
            if lead.outreachStatus == .closedLost || eligibility.lastOutcome == .notInterested {
                Button("Reactivate lead") {
                    Task {
                        do {
                            try await viewModel.reactivateLead(lead.id)
                            showBanner("Lead reactivated")
                        } catch {
                            showBanner(error.localizedDescription)
                        }
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusMedium))
    }

    private func notesSection(_ lead: Business) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                notesExpanded.toggle()
            } label: {
                HStack {
                    Text("Internal notes")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(LeadForgeTheme.fieldLabel)
                    Spacer()
                    Text(notesExpanded ? "Collapse" : "Expand")
                        .font(.caption)
                        .foregroundStyle(LeadForgeTheme.selectedAccent)
                    Image(systemName: notesExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(LeadForgeTheme.mutedText)
                }
            }
            .buttonStyle(.plain)

            TextEditor(text: $notesText)
                .font(.system(size: 13))
                .frame(height: notesExpanded ? 96 : 40)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(LeadForgeTheme.inputBackground)
                .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
                .overlay(alignment: .topLeading) {
                    if notesText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("Add a conversation note")
                            .font(.system(size: 13))
                            .foregroundStyle(LeadForgeTheme.mutedText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .allowsHitTesting(false)
                    }
                }
                .onChange(of: notesText) { _, newValue in
                    scheduleNotesSave(for: lead.id, notes: newValue)
                }
        }
    }

    private func followUpSection(_ lead: Business) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Reminder and meeting")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            labeled("Follow-up", LeadFormatting.followUpLabel(lead.followUpDate))
            labeled("Next action", lead.nextAction?.rawValue ?? "None")
            if let reminderID = PreviewReminderStore.reminderID(for: lead.id) {
                labeled("Preview reminder", reminderID)
            } else {
                Text("No stored reminder or meeting identifier for this lead.")
                    .font(.system(size: 12))
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }
        }
    }

    private func activitySection(_ lead: Business) -> some View {
        let recent = lead.outreachHistory.sorted { $0.occurredAt > $1.occurredAt }
        return VStack(alignment: .leading, spacing: 8) {
            Text("History")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)

            if recent.isEmpty {
                Text("No outreach recorded yet.")
                    .font(.system(size: 12))
                    .foregroundStyle(LeadForgeTheme.mutedText)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(recent) { action in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: action.actionType.systemImage)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(LeadForgeTheme.selectedAccent)
                                .frame(width: 16)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(action.notes.isEmpty ? action.actionType.rawValue : action.notes)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(LeadForgeTheme.bodyText)
                                        .lineLimit(3)
                                    Spacer()
                                    Text(LeadFormatting.relativeTimestamp(action.occurredAt))
                                        .font(.caption2)
                                        .foregroundStyle(LeadForgeTheme.mutedText)
                                }
                                Text(action.actionType.rawValue)
                                    .font(.caption2)
                                    .foregroundStyle(LeadForgeTheme.mutedText)
                            }
                        }
                    }
                }
            }
        }
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            Text(value)
                .font(.system(size: 13))
                .foregroundStyle(LeadForgeTheme.bodyText)
                .textSelection(.enabled)
        }
    }

    private func labeledCopy(_ title: String, _ value: String, copy: @escaping () -> Void) -> some View {
        HStack(alignment: .top) {
            labeled(title, value)
            Spacer()
            Button("Copy", action: copy)
                .buttonStyle(SecondaryButtonStyle())
                .disabled(value.isEmpty || value.hasPrefix("No "))
        }
    }

    private func lastContactLabel(_ lead: Business) -> String {
        let eligibility = viewModel.eligibility(for: lead)
        if let date = eligibility.lastAttemptAt ?? lead.outreachHistory.map(\.occurredAt).max() {
            return LeadFormatting.formattedTimestamp(date)
        }
        return "Never contacted"
    }

    private func loadLead(_ lead: Business) {
        isLoadingLead = true
        notesText = lead.conversationNotes()
        phoneText = lead.phone ?? ""
        emailText = lead.email ?? ""
        contactNameText = lead.contactName ?? ""
        Task { @MainActor in
            isLoadingLead = false
        }
    }

    private func pipelineBinding(for lead: Business) -> Binding<OutreachStatus> {
        Binding(
            get: { lead.outreachStatus },
            set: { viewModel.updateOutreachState(for: lead.id, status: $0, nextAction: lead.nextAction, followUpDate: lead.followUpDate) }
        )
    }

    private func priorityBinding(for lead: Business) -> Binding<Priority> {
        Binding(
            get: { lead.priorityScore == .unscored ? .high : lead.priorityScore },
            set: { viewModel.updatePriority($0, for: lead.id) }
        )
    }

    private func scheduleNotesSave(for leadID: String, notes: String) {
        guard !isLoadingLead else { return }
        guard let lead = viewModel.selectedLead, lead.id == leadID else { return }
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed == lead.conversationNotes() { return }

        notesSaveTask?.cancel()
        notesSaveTask = Task {
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            viewModel.updateNotes(trimmed, for: leadID)
        }
    }

    private func saveContact(for lead: Business) async {
        isSavingContact = true
        defer { isSavingContact = false }
        do {
            try await viewModel.persistLeadContact(
                leadID: lead.id,
                phone: phoneText,
                email: emailText,
                contactName: contactNameText
            )
            showBanner("Contact saved")
        } catch {
            showBanner(error.localizedDescription)
        }
    }

    private func openWebsite(_ lead: Business) {
        guard let url = LeadFormatting.storedWebsiteURL(for: lead) else { return }
        PlatformURL.open(url)
    }

    private func openMaps(_ lead: Business) {
        guard let url = LeadFormatting.storedMapsURL(for: lead) else { return }
        PlatformURL.open(url)
    }

    private func copyValue(_ value: String, label: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        PlatformClipboard.copy(trimmed)
        showBanner("\(label) copied")
    }

    private func showBanner(_ message: String) {
        bannerTask?.cancel()
        withAnimation {
            bannerMessage = message
        }
        bannerTask = Task {
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            withAnimation {
                bannerMessage = nil
            }
        }
    }
}
