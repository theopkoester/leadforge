import SwiftUI

struct SettingsView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        Form {
            Section("LeadFinder API") {
                LabeledContent("Base URL", value: APIConfiguration.baseURL.absoluteString)
                LabeledContent("Mode", value: viewModel.usesAPI ? "Live API" : "Mock preview")
                Text("Override the production URL with the LEADFINDER_API_BASE_URL environment variable.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if viewModel.usesAPI, let usage = viewModel.placesUsage {
                Section("Google Places usage") {
                    LabeledContent("Month", value: usage.month)
                    LabeledContent("Requests", value: "\(usage.requestCount) / \(usage.limit)")
                    LabeledContent("Remaining", value: "\(usage.remaining)")
                    ProgressView(
                        value: Double(min(usage.requestCount, usage.limit)),
                        total: Double(max(usage.limit, 1))
                    )
                }
            }

            Section("Call queue") {
                Stepper(
                    "No-answer retry: \(viewModel.callQueueSettings.noAnswerHours) hours",
                    value: $viewModel.callQueueSettings.noAnswerHours,
                    in: 1...168
                )
                Stepper(
                    "Voicemail retry: \(viewModel.callQueueSettings.voicemailHours) hours",
                    value: $viewModel.callQueueSettings.voicemailHours,
                    in: 1...336
                )
                Toggle(
                    "Limit unanswered attempts",
                    isOn: Binding(
                        get: { viewModel.callQueueSettings.maxUnansweredAttempts != nil },
                        set: { enabled in
                            viewModel.callQueueSettings.maxUnansweredAttempts = enabled ? 5 : nil
                        }
                    )
                )
                if viewModel.callQueueSettings.maxUnansweredAttempts != nil {
                    Stepper(
                        "Max unanswered attempts: \(viewModel.callQueueSettings.maxUnansweredAttempts ?? 5)",
                        value: Binding(
                            get: { viewModel.callQueueSettings.maxUnansweredAttempts ?? 5 },
                            set: { viewModel.callQueueSettings.maxUnansweredAttempts = $0 }
                        ),
                        in: 1...20
                    )
                }
                Picker("Prioritize", selection: $viewModel.callQueueSettings.priorityMode) {
                    ForEach(QueuePriorityMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                Toggle("Automatic advancement", isOn: $viewModel.callQueueSettings.automaticAdvancement)
                Text(viewModel.usesCallQueueAPI
                     ? "Routine unanswered calls wait out these intervals and do not create Reminders. Retry intervals and the unanswered limit save to the LeadFinder API. Priority and automatic advancement stay on this device."
                     : "Routine unanswered calls wait out these intervals and do not create Reminders. Settings stay on this device until the backend stores queue policy.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .onChange(of: viewModel.callQueueSettings) { _, _ in
                viewModel.saveCallQueueSettings()
            }

            Section("Appearance") {
                Text("LeadForge follows the system light or dark appearance.")
                    .foregroundStyle(.secondary)
            }

            Section("Data") {
                Button("Refresh Leads") {
                    Task { await viewModel.refreshLeads() }
                }
                .disabled(viewModel.isLoading || viewModel.isSearching)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
    }
}
