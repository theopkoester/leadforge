import SwiftUI
#if os(macOS)
import AppKit
#endif

struct PowerDialerQueueView: View {
    @Bindable var viewModel: AppViewModel
    @State private var showFilterSheet = false
    @State private var completedExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            queueToolbar
            ActiveFilterPillsRow(viewModel: viewModel, scope: .dialer)
                .padding(.horizontal, 12)
                .padding(.vertical, viewModel.dialerFilters.hasActiveInboxFilters ? 8 : 0)
            eligibilityScopePicker
            if let message = viewModel.dialerFilterHoldMessage {
                VStack(alignment: .leading, spacing: 6) {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(LeadForgeTheme.bodyText)
                    Button("Discard unsaved work") {
                        viewModel.discardDialerUnsavedWork()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
            if viewModel.dialerQueueLeads.isEmpty && (viewModel.dialerSession?.completedIDs.isEmpty ?? true) {
                ContentUnavailableView(
                    "No matching eligible leads",
                    systemImage: "phone.connection",
                    description: Text("Adjust Power Dialer filters or wait until cooling-down leads become eligible. Filters cannot add ineligible leads.")
                )
            } else if let session = viewModel.dialerSession, !session.leadIDs.isEmpty {
                queueList(session)
            } else {
                ContentUnavailableView(
                    "No leads to dial",
                    systemImage: "phone.connection",
                    description: Text("Eligible leads that match the current Power Dialer filters appear here.")
                )
            }
        }
        .background(LeadForgeTheme.listBackground)
        .navigationTitle("Power Dialer")
        .sheet(isPresented: $showFilterSheet) {
            InboxFilterSheet(viewModel: viewModel, scope: .dialer)
        }
        .onAppear {
            viewModel.startDialerSessionIfNeeded()
            if viewModel.debugPresentDialerFilters {
                showFilterSheet = true
            }
            #if DEBUG
            if ProcessInfo.processInfo.environment["LEADFORGE_DIALER_EXPAND_COMPLETED"] == "1" {
                completedExpanded = true
            }
            #endif
        }
        .onChange(of: viewModel.debugPresentDialerFilters) { _, present in
            if present {
                showFilterSheet = true
            }
        }
    }

    private var queueToolbar: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Search eligible leads", text: dialerSearchBinding)
                .textFieldStyle(LeadForgeTextFieldStyle())

            HStack(spacing: 8) {
                Button {
                    showFilterSheet = true
                } label: {
                    Label("Filters", systemImage: "line.3.horizontal.decrease")
                }
                .buttonStyle(SecondaryButtonStyle())

                Menu {
                    ForEach(LeadSortOption.allCases) { option in
                        Button(option.label) {
                            viewModel.setSortOption(option, for: .dialer)
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(viewModel.dialerSortOption.label)
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                    }
                    .font(.system(size: 12, weight: .semibold))
                }
                .menuStyle(.borderlessButton)

                Spacer(minLength: 4)

                Text("\(viewModel.dialerQueueLeads.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(LeadForgeTheme.mutedText)
            }

        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var eligibilityScopePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(DialerEligibilityScope.allCases) { scope in
                    Button(scope.rawValue) {
                        viewModel.setDialerEligibilityScope(scope)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        viewModel.dialerEligibilityScope == scope
                            ? LeadForgeTheme.selectedRowFill
                            : LeadForgeTheme.cardBackground
                    )
                    .foregroundStyle(
                        viewModel.dialerEligibilityScope == scope
                            ? Color.white
                            : LeadForgeTheme.bodyText
                    )
                    .clipShape(Capsule())
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var dialerSearchBinding: Binding<String> {
        Binding(
            get: { viewModel.dialerFilters.searchText },
            set: { newValue in
                var updated = viewModel.dialerFilters
                updated.searchText = newValue
                viewModel.setFilters(updated, for: .dialer)
            }
        )
    }

    private func queueList(_ session: DialerSession) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                queueSection(title: "Current", ids: currentQueueIDs(session), session: session, emptyText: nil)
                queueSection(title: "Remaining", ids: remainingIDs(session), session: session, emptyText: "None")
                completedQueueSection(session)
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 12)
        }
    }

    private func currentQueueIDs(_ session: DialerSession) -> [String] {
        if let active = session.activeLeadID, !session.completedIDs.contains(active) {
            return [active]
        }
        return session.currentLeadID.map { [$0] } ?? []
    }

    private func remainingIDs(_ session: DialerSession) -> [String] {
        let currentIDs = Set(currentQueueIDs(session))
        return session.leadIDs.filter { id in
            !currentIDs.contains(id) && !session.completedIDs.contains(id)
        }
    }

    @ViewBuilder
    private func completedQueueSection(_ session: DialerSession) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                completedExpanded.toggle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: completedExpanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                    Text("Completed")
                        .font(.system(size: 11, weight: .semibold))
                    Spacer(minLength: 4)
                    Text("\(session.completedIDs.count)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                }
                .foregroundStyle(LeadForgeTheme.fieldLabel)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(completedExpanded ? "Collapse Completed" : "Expand Completed")

            if completedExpanded {
                if session.completedIDs.isEmpty {
                    Text("None yet")
                        .font(.system(size: 11))
                        .foregroundStyle(LeadForgeTheme.mutedText)
                        .padding(.horizontal, 4)
                } else {
                    queueRows(ids: session.completedIDs, session: session)
                }
            }
        }
    }

    @ViewBuilder
    private func queueSection(title: String, ids: [String], session: DialerSession, emptyText: String?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            if ids.isEmpty, let emptyText {
                Text(emptyText)
                    .font(.system(size: 11))
                    .foregroundStyle(LeadForgeTheme.mutedText)
                    .padding(.horizontal, 4)
            } else {
                queueRows(ids: ids, session: session)
            }
        }
    }

    @ViewBuilder
    private func queueRows(ids: [String], session: DialerSession) -> some View {
        ForEach(ids, id: \.self) { id in
            if let lead = viewModel.dialerLead(for: id) {
                Button {
                    viewModel.selectDialerLead(id)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lead.name)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(id == session.currentLeadID ? Color.white : LeadForgeTheme.primaryText)
                            .lineLimit(1)
                        Text(LeadFormatting.categoryLocation(lead))
                            .font(.system(size: 11))
                            .foregroundStyle(id == session.currentLeadID ? Color.white.opacity(0.86) : LeadForgeTheme.mutedText)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(
                        id == session.currentLeadID
                            ? LeadForgeTheme.selectedRowFill
                            : LeadForgeTheme.cardBackground
                    )
                    .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct PowerDialerView: View {
    @Bindable var viewModel: AppViewModel

    @State private var notesText = ""
    @State private var notesFocused = false
    @FocusState private var notesFieldFocused: Bool
    @State private var bannerMessage: String?
    @State private var showReminderSheet = false
    @State private var showMeetingSheet = false
    @State private var reminderDate = Date().addingTimeInterval(24 * 60 * 60)
    @State private var meetingDate = Date().addingTimeInterval(24 * 60 * 60)
    #if os(macOS)
    @State private var keyMonitor: Any?
    #endif

    var body: some View {
        Group {
            if let session = viewModel.dialerSession,
               let leadID = session.currentLeadID,
               let lead = viewModel.dialerLead(for: leadID) {
                dialerBody(lead: lead, session: session)
            } else {
                ContentUnavailableView(
                    "Power Dialer",
                    systemImage: "phone.connection",
                    description: Text("Open Power Dialer to start a calling session from eligible leads.")
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LeadForgeTheme.panelBackground)
        .navigationTitle("Power Dialer")
        .onAppear {
            viewModel.startDialerSessionIfNeeded()
            notesText = viewModel.dialerSession?.notes ?? ""
            installKeyMonitor()
        }
        .onDisappear {
            removeKeyMonitor()
        }
        .onChange(of: viewModel.dialerSession?.currentLeadID) { _, _ in
            notesText = viewModel.dialerSession?.notes ?? ""
        }
        .sheet(isPresented: $showReminderSheet) {
            scheduleSheet(title: "Create Reminder", date: $reminderDate, confirmTitle: "Save Reminder") {
                if let lead = currentLead {
                    await createReminder(for: lead)
                }
            }
        }
        .sheet(isPresented: $showMeetingSheet) {
            scheduleSheet(title: "Schedule Meeting", date: $meetingDate, confirmTitle: "Save Meeting") {
                if let lead = currentLead {
                    await createMeeting(for: lead)
                }
            }
        }
        .sheet(item: $viewModel.pendingFollowUp) { followUp in
            OutcomeFollowUpSheet(viewModel: viewModel, followUp: followUp)
        }
        .overlay(alignment: .top) {
            if let bannerMessage {
                Text(bannerMessage)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(.top, 8)
            }
        }
    }

    private var currentLead: Business? {
        guard let id = viewModel.dialerSession?.currentLeadID else { return nil }
        return viewModel.dialerLead(for: id)
    }

    private func dialerBody(lead: Business, session: DialerSession) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                sessionBar(session)
                callingCard(lead, session: session)
                outcomeGrid(session)
                notesSection
                actionRow(session)
                if !session.isViewingCompletedLead {
                    Button {
                        saveAndNext()
                    } label: {
                        Label("Save and Next", systemImage: "arrow.right.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle(wide: true))
                    .disabled(session.isPaused || session.selectedOutcome == nil)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .opacity(session.isPaused ? 0.72 : 1)
    }

    private func sessionBar(_ session: DialerSession) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                HStack(spacing: 8) {
                    stat("Attempted", session.attempted)
                    stat("Reached", session.reached)
                    stat("Interested", session.interested)
                    stat("Remaining", session.remainingCount)
                }
                #if os(macOS)
                Button(session.isPaused ? "Resume" : "Pause") {
                    viewModel.toggleDialerPause()
                }
                .buttonStyle(SecondaryButtonStyle())
                Button("End") {
                    viewModel.endDialerSession()
                }
                .buttonStyle(SecondaryButtonStyle())
                #endif
            }
            #if os(iOS)
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                Button(session.isPaused ? "Resume" : "Pause") {
                    viewModel.toggleDialerPause()
                }
                .buttonStyle(SecondaryButtonStyle())
                Button("End") {
                    viewModel.endDialerSession()
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            #endif
        }
    }

    private func stat(_ title: String, _ value: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("\(value)")
                .font(.system(size: 28, weight: .bold).monospacedDigit())
                .foregroundStyle(LeadForgeTheme.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusMedium))
    }

    private func callingCard(_ lead: Business, session: DialerSession) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 16) {
                dialerLeadSummary(lead)
                dialerLinkButtons(lead)
                    .frame(width: 188)
            }

            if session.isViewingCompletedLead {
                completedOutcomeBanner(session, leadID: lead.id)
            } else {
                Button {
                    placeCall(lead)
                } label: {
                    Label(lead.phone ?? "No phone on file", systemImage: "phone.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CallButtonStyle(large: true))
                .frame(maxWidth: .infinity)
                .disabled(session.isPaused || (lead.phone ?? "").isEmpty)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusLarge))
    }

    private func dialerLeadSummary(_ lead: Business) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(lead.name)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(LeadForgeTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text(LeadFormatting.categoryLocation(lead))
                .font(.system(size: 14))
                .foregroundStyle(LeadForgeTheme.mutedText)
            CompactStatusChip(
                text: lead.websiteType.displayLabel,
                variant: LeadFormatting.websiteBadgeVariant(lead)
            )
            Text(LeadFormatting.compactAuditSummary(lead))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LeadForgeTheme.bodyText)
                .fixedSize(horizontal: false, vertical: true)
            Text(lead.phone ?? "No phone on file")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.primaryText)
                .textSelection(.enabled)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            dialerEligibility(lead)
        }
    }

    private func dialerLinkButtons(_ lead: Business) -> some View {
        VStack(spacing: 8) {
            dialerLinkControl(
                title: "Google Business Profile",
                enabled: LeadFormatting.storedMapsURL(for: lead) != nil
            ) {
                if let url = LeadFormatting.storedMapsURL(for: lead) {
                    PlatformURL.open(url)
                }
            }

            if LeadFormatting.storedWebsiteURL(for: lead) != nil {
                dialerLinkControl(title: "Website", enabled: true) {
                    if let url = LeadFormatting.storedWebsiteURL(for: lead) {
                        PlatformURL.open(url)
                    }
                }
            } else {
                dialerLinkChrome(title: lead.websiteType == .unverified ? "Unverified" : "No Website", enabled: false)
                    .accessibilityAddTraits(.isStaticText)
            }
        }
        .frame(width: 188)
    }

    private func dialerLinkControl(title: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            dialerLinkChrome(title: title, enabled: enabled)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func dialerLinkChrome(title: String, enabled: Bool) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(enabled ? LeadForgeTheme.primaryText : LeadForgeTheme.mutedText)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 8)
            .background(enabled ? LeadForgeTheme.cardBackground : LeadForgeTheme.inputBackground)
            .overlay(
                RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
    }

    @ViewBuilder
    private func dialerEligibility(_ lead: Business) -> some View {
        let eligibility = viewModel.eligibility(for: lead)
        if let category = eligibility.category {
            Text(category.rawValue)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.bodyText)
        }
        if eligibility.category == .coolingDown, let next = eligibility.nextEligibleCallAt {
            Text("Next eligible call: \(LeadFormatting.formattedTimestamp(next))")
                .font(.system(size: 13))
                .foregroundStyle(LeadForgeTheme.mutedText)
        }
    }

    private func actionRow(_ session: DialerSession) -> some View {
        #if os(iOS)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                reminderAndMeetingButtons(session)
            }
            HStack(spacing: 10) {
                navigationButtons(session)
            }
        }
        #else
        HStack(spacing: 10) {
            reminderAndMeetingButtons(session)
            Spacer()
            navigationButtons(session)
        }
        #endif
    }

    @ViewBuilder
    private func reminderAndMeetingButtons(_ session: DialerSession) -> some View {
        Button {
            reminderDate = Date().addingTimeInterval(24 * 60 * 60)
            showReminderSheet = true
        } label: {
            Label("Create Reminder", systemImage: "bell")
        }
        .buttonStyle(SecondaryButtonStyle())
        .disabled(session.isPaused)

        Button {
            meetingDate = Date().addingTimeInterval(24 * 60 * 60)
            showMeetingSheet = true
        } label: {
            Label("Schedule Meeting", systemImage: "calendar")
        }
        .buttonStyle(SecondaryButtonStyle())
        .disabled(session.isPaused)
    }

    @ViewBuilder
    private func navigationButtons(_ session: DialerSession) -> some View {
        Button("Previous") { viewModel.previousDialerLead() }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(session.currentIndex == 0 || session.isPaused)
        Button("Next") { viewModel.requestDialerAdvance() }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(session.isPaused)
        Button("Skip") { viewModel.skipDialerLead() }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(session.isPaused || session.isViewingCompletedLead)
    }

    private func completedOutcomeBanner(_ session: DialerSession, leadID: String) -> some View {
        let outcome = session.selectedOutcome ?? session.recordedOutcome(for: leadID)
        return VStack(alignment: .leading, spacing: 4) {
            Text("Recorded outcome")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            Text(outcome?.rawValue ?? "Outcome not recorded")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(LeadForgeTheme.inputBackground)
        .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
        .accessibilityElement(children: .combine)
    }

    private func outcomeGrid(_ session: DialerSession) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Outcome")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                ForEach(CallOutcome.dialerGrid) { outcome in
                    OutcomeButton(
                        outcome: outcome,
                        shortcut: outcome.shortcutNumber,
                        isSelected: session.selectedOutcome == outcome,
                        prominent: true
                    ) {
                        viewModel.selectDialerOutcome(outcome)
                    }
                }
            }
            .disabled(session.isPaused || session.isViewingCompletedLead)
        }
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Notes")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LeadForgeTheme.fieldLabel)
            TextEditor(text: $notesText)
                .font(.system(size: 13))
                .focused($notesFieldFocused)
                .frame(height: 52)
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
                    viewModel.updateDialerNotes(newValue)
                }
        }
    }

    private func scheduleSheet(
        title: String,
        date: Binding<Date>,
        confirmTitle: String,
        onConfirm: @escaping () async -> Void
    ) -> some View {
        NavigationStack {
            Form {
                DatePicker("When", selection: date, displayedComponents: [.date, .hourAndMinute])
            }
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showReminderSheet = false
                        showMeetingSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(confirmTitle) {
                        Task { await onConfirm() }
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 360, minHeight: 180)
        #endif
    }

    private func placeCall(_ lead: Business) {
        guard viewModel.dialerSession?.isViewingCompletedLead != true else { return }
        guard let phone = lead.phone else { return }
        Task {
            let started = await PlatformPhone.placeCall(to: phone)
            if started {
                viewModel.recordDialerCallAttempt()
            } else {
                bannerMessage = "Couldn't start the call."
            }
        }
    }

    private func saveAndNext() {
        viewModel.saveAndAdvanceDialer()
        notesText = viewModel.dialerSession?.notes ?? ""
        if viewModel.pendingFollowUp != nil {
            bannerMessage = "Finish the follow-up before advancing."
        } else if !viewModel.callQueueSettings.automaticAdvancement {
            bannerMessage = "Outcome saved. Advance when ready."
        }
    }

    private func createReminder(for lead: Business) async {
        do {
            _ = try await EventSchedulingService.shared.createReminder(
                title: "Follow up: \(lead.name)",
                notes: LeadFormatting.categoryLocation(lead),
                dueDate: reminderDate
            )
            try await viewModel.persistOutreachAction(
                for: lead.id,
                actionType: .followUpScheduled,
                notes: "Reminder created for \(LeadFormatting.formattedTimestamp(reminderDate))"
            )
            showReminderSheet = false
            bannerMessage = "Reminder saved"
        } catch {
            viewModel.lastError = error.localizedDescription
            bannerMessage = error.localizedDescription
        }
    }

    private func createMeeting(for lead: Business) async {
        do {
            try await EventSchedulingService.shared.createMeeting(
                title: "Meeting: \(lead.name)",
                notes: LeadFormatting.categoryLocation(lead),
                startDate: meetingDate
            )
            try await viewModel.persistOutreachAction(
                for: lead.id,
                actionType: .meeting,
                notes: "Meeting scheduled for \(LeadFormatting.formattedTimestamp(meetingDate))"
            )
            showMeetingSheet = false
            bannerMessage = "Meeting saved"
        } catch {
            viewModel.lastError = error.localizedDescription
            bannerMessage = error.localizedDescription
        }
    }

    private func installKeyMonitor() {
        #if os(macOS)
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handleKey(event) ? nil : event
        }
        #endif
    }

    private func removeKeyMonitor() {
        #if os(macOS)
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        #endif
    }

    #if os(macOS)
    private func handleKey(_ event: NSEvent) -> Bool {
        guard viewModel.destination == .powerDialer else { return false }
        guard viewModel.dialerSession?.isPaused != true else { return false }
        if notesFieldFocused { return false }
        if isTextInputActive() { return false }

        if event.modifierFlags.contains(.command) {
            if event.keyCode == 36 { // Return
                if viewModel.dialerSession?.isViewingCompletedLead != true {
                    saveAndNext()
                }
                return true
            }
            if event.keyCode == 123 { // Left
                viewModel.previousDialerLead()
                return true
            }
            if event.keyCode == 124 { // Right
                viewModel.requestDialerAdvance()
                return true
            }
            return false
        }

        if event.charactersIgnoringModifiers == " " {
            if viewModel.dialerSession?.isViewingCompletedLead == true {
                return true
            }
            if let lead = currentLead {
                placeCall(lead)
            }
            return true
        }

        if let chars = event.charactersIgnoringModifiers, let number = Int(chars),
           let outcome = CallOutcome.dialerGrid.first(where: { $0.shortcutNumber == number }) {
            if viewModel.dialerSession?.isViewingCompletedLead == true {
                return true
            }
            viewModel.selectDialerOutcome(outcome)
            return true
        }
        return false
    }

    private func isTextInputActive() -> Bool {
        guard let responder = NSApp.keyWindow?.firstResponder else { return false }
        return responder is NSTextView || responder is NSTextField
    }
    #endif
}
