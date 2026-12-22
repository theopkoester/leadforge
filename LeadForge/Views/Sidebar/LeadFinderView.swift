import SwiftUI

struct LeadFinderView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        Form {
            Section("Search") {
                TextField("Business type", text: $viewModel.searchForm.keyword, prompt: Text("e.g. roofing, plumbing"))
                    .onSubmit(submitSearch)
                TextField("City", text: $viewModel.searchForm.city, prompt: Text("Lakeland"))
                    .onSubmit(submitSearch)
                TextField("State", text: $viewModel.searchForm.state, prompt: Text("FL"))
                    .onSubmit(submitSearch)
            }

            Section("Google Places") {
                Text("A Google search returns every result Google provides.")
                    .foregroundStyle(.secondary)
                if viewModel.usesAPI, let usage = viewModel.placesUsage {
                    LabeledContent("API requests") {
                        Text("\(usage.requestCount) / \(usage.limit)")
                            .monospacedDigit()
                    }
                    ProgressView(
                        value: Double(min(usage.requestCount, usage.limit)),
                        total: Double(max(usage.limit, 1))
                    )
                    Text(usage.remaining == 0 ? "Monthly limit reached" : "Used in \(usage.month)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Button(viewModel.isSearching ? "Searching…" : "Run Search") {
                    Task { await viewModel.runSearch() }
                }
                .keyboardShortcut(.return, modifiers: .command)

                Button("Refresh Leads") {
                    Task { await viewModel.refreshLeads() }
                }
                .disabled(viewModel.isSearching || viewModel.isLoading)
            }

            if viewModel.isSearching, let pending = viewModel.pendingSearch {
                Section("Progress") {
                    ProgressView()
                    Text(pending.buttonTitle.replacingOccurrences(of: "\n", with: " · "))
                    Text("Waiting for the LeadFinder API to finish discovery and website scoring.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if viewModel.queuedSearchCount > 0 {
                        Text(viewModel.queuedSearchCount == 1 ? "1 search queued" : "\(viewModel.queuedSearchCount) searches queued")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if let summary = viewModel.lastSearchSummary {
                Section("Results") {
                    Text(summary)
                    Button("Open Lead Inbox") {
                        viewModel.destination = .inbox
                    }
                }
            }

            Section("Previous searches") {
                if viewModel.searchHistory.isEmpty {
                    Text("No previous searches yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.searchHistory.prefix(8)) { entry in
                        Button {
                            viewModel.applyHistory(entry)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.keyword.isEmpty ? "Search" : entry.keyword)
                                Text("\(entry.locationLabel) · \(entry.resultCount) results · \(entry.status.rawValue)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Button("Open Search History") {
                        viewModel.destination = .searchHistory
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Find Leads")
        .toolbar {
            ToolbarItem {
                Button("History") {
                    viewModel.destination = .searchHistory
                }
            }
        }
    }

    private func submitSearch() {
        Task { await viewModel.runSearch() }
    }
}

struct FindLeadsResultsView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if viewModel.searchHistory.isEmpty && viewModel.pendingSearch == nil {
                ContentUnavailableView(
                    "No searches yet",
                    systemImage: "clock",
                    description: Text("Run a search to see previous results here.")
                )
            } else {
                List {
                    if let pending = viewModel.pendingSearch {
                        Section("In progress") {
                            Text(pending.buttonTitle.replacingOccurrences(of: "\n", with: " · "))
                        }
                    }
                    Section("Previous searches") {
                        ForEach(viewModel.searchHistory) { entry in
                            Button {
                                viewModel.applyHistory(entry)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.keyword.isEmpty ? "Search" : entry.keyword)
                                        .font(.headline)
                                    Text("\(entry.locationLabel) · \(entry.resultCount) results · \(entry.status.rawValue)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .navigationTitle("Previous Searches")
    }
}
