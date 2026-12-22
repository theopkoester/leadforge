import SwiftUI

struct SearchHistoryView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        Group {
            if viewModel.searchHistory.isEmpty && viewModel.pendingSearch == nil {
                ContentUnavailableView(
                    "No search history yet",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Run a search from Find Leads to build history.")
                )
            } else {
                List {
                    if let pending = viewModel.pendingSearch {
                        Section("In progress") {
                            Text(pending.buttonTitle.replacingOccurrences(of: "\n", with: " · "))
                        }
                    }
                    ForEach(viewModel.searchHistory) { entry in
                        Button {
                            viewModel.applyHistory(entry)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.keyword.isEmpty ? "Search" : entry.keyword)
                                        .font(.headline)
                                    Text(historySubtitle(entry))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.uturn.backward")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                        .platformHelp(LeadFormatting.historyTooltip(entry))
                    }
                }
            }
        }
        .navigationTitle("Search History")
        .toolbar {
            ToolbarItem {
                Button("Find Leads") {
                    viewModel.destination = .findLeads
                }
            }
        }
    }

    private func historySubtitle(_ entry: SearchHistoryEntry) -> String {
        let source = entry.useSampleData ? "Sample data" : "Google Places"
        if entry.status == .failed, let error = entry.errorMessage, !error.isEmpty {
            return "\(entry.locationLabel) · \(entry.status.rawValue) · \(error)"
        }
        return "\(entry.locationLabel) · \(entry.resultCount) results · \(source) · \(entry.status.rawValue)"
    }
}
