import SwiftUI

struct LeadWorkspaceView: View {
    @Bindable var viewModel: AppViewModel
    var columnVisibility: Binding<NavigationSplitViewVisibility>? = nil
    var showLeadFinder: Binding<Bool>? = nil

    @State private var notesText = ""
    @State private var notesSaveTask: Task<Void, Never>?
    @State private var showArchiveConfirmation = false
    @State private var bannerMessage: String?
    @State private var bannerTask: Task<Void, Never>?
    @State private var isLoadingLead = false

    var body: some View {
        Group {
            if let lead = viewModel.selectedLead {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        profileSection(lead)
                        auditSection(lead)
                        notesSection(lead)
                        OutreachTrackingView(lead: lead, viewModel: viewModel)
                    }
                    .padding(16)
                }
                .background(LeadForgeTheme.panelBackground)
                .scrollContentBackground(.hidden)
                .navigationTitle(lead.name)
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
                            .transition(.move(edge: .top).combined(with: .opacity))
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
                    description: Text("Choose a lead to view details and outreach tools.")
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

    @ViewBuilder
    private func profileSection(_ lead: Business) -> some View {
        SectionCard(title: "Lead Profile") {
            Text(lead.name)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(LeadForgeTheme.primaryText)

            LabeledContent("Category", value: lead.searchKeyword?.isEmpty == false ? lead.searchKeyword! : "—")
            LabeledContent("Pipeline", value: lead.outreachStatus.rawValue)

            HStack(spacing: 8) {
                BadgeView(
                    text: lead.manualPriority ? "\(lead.priorityScore.rawValue) (manual)" : lead.priorityScore.rawValue,
                    variant: lead.priorityScore.badgeVariant
                )
                BadgeView(text: "Website \(lead.websiteQualityScore)/100", variant: .score)
                BadgeView(text: lead.outreachStatus.rawValue, variant: lead.outreachStatus.badgeVariant)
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

            LabeledContent("Address", value: lead.address ?? "—")
            LabeledContent("Website", value: lead.displayWebsite.isEmpty ? "—" : lead.displayWebsite)
            LabeledContent("Google Maps", value: {
                let maps = lead.googleMapsURL ?? ""
                return maps.isEmpty ? "—" : maps
            }())

            HStack(spacing: 8) {
                Text("Phone")
                    .font(.system(size: 12))
                    .foregroundStyle(LeadForgeTheme.fieldLabel)
                Text(lead.phone ?? "No phone on file")
                    .foregroundStyle(LeadForgeTheme.bodyText)
                    .textSelection(.enabled)
                Spacer(minLength: 8)
                Button {
                    placeCall(lead.phone)
                } label: {
                    Label("Call", systemImage: "phone.fill")
                }
                .buttonStyle(CallButtonStyle())
                .disabled((lead.phone ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .platformHelp("Call through the Phone app on this Mac, using your iPhone")
            }

            HStack(spacing: 8) {
                Button("Website") { openURL(lead.displayWebsite) }
                    .disabled(lead.displayWebsite.isEmpty)
                Button("Google Maps") { openURL(lead.googleMapsURL) }
                    .disabled((lead.googleMapsURL ?? "").isEmpty)
                Button("Copy Phone") { copyPhone(lead.phone) }
                    .disabled((lead.phone ?? "").isEmpty)
                if lead.archived {
                    Button("Restore") {
                        viewModel.unarchiveLead(lead.id)
                    }
                } else {
                    Button("Archive") {
                        showArchiveConfirmation = true
                    }
                    .buttonStyle(DangerButtonStyle())
                }
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    private func auditSection(_ lead: Business) -> some View {
        SectionCard(title: "Website Audit Summary") {
            Text(LeadFormatting.auditSummary(lead))
                .foregroundStyle(LeadForgeTheme.bodyText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func notesSection(_ lead: Business) -> some View {
        SectionCard(title: "Internal Notes") {
            Text("Saves automatically as you type.")
                .font(.subheadline)
                .foregroundStyle(LeadForgeTheme.mutedText)
            TextEditor(text: $notesText)
                .frame(minHeight: 130)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(LeadForgeTheme.inputBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
                )
                .onChange(of: notesText) { _, newValue in
                    scheduleNotesSave(for: lead.id, notes: newValue)
                }
        }
    }

    private func loadLead(_ lead: Business) {
        isLoadingLead = true
        notesText = lead.combinedNotes()
        Task { @MainActor in
            isLoadingLead = false
        }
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
        if trimmed == lead.combinedNotes() { return }

        notesSaveTask?.cancel()
        notesSaveTask = Task {
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            viewModel.updateNotes(trimmed, for: leadID)
        }
    }

    private func openURL(_ string: String?) {
        guard let string, let url = URL(string: string) else { return }
        PlatformURL.open(url)
    }

    private func copyPhone(_ phone: String?) {
        guard let phone else { return }
        PlatformClipboard.copy(phone)
        showBanner("Phone copied")
    }

    private func placeCall(_ phone: String?) {
        guard let phone else { return }
        Task {
            let started = await PlatformPhone.placeCall(to: phone)
            if !started {
                showBanner("Couldn't start the call. Turn on Calls from iPhone and keep your iPhone nearby.")
            }
        }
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

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(LeadForgeTheme.primaryButton.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(LeadForgeTheme.cardBackground.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(LeadForgeTheme.bodyText)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
    }
}

struct CallButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        CallButtonLabel(configuration: configuration)
    }
}

private struct CallButtonLabel: View {
    @Environment(\.isEnabled) private var isEnabled
    let configuration: ButtonStyleConfiguration

    var body: some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Color(red: 0.024, green: 0.373, blue: 0.275)
                    .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            )
            .foregroundStyle(.white.opacity(isEnabled ? 1 : 0.7))
            .clipShape(Capsule())
    }
}

struct DangerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(LeadForgeTheme.dangerButton.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
