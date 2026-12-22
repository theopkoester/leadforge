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
