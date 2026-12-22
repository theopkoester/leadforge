import SwiftUI

struct SearchHistorySheet: View {
    @Bindable var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if viewModel.pendingSearch == nil && viewModel.searchHistory.isEmpty {
                        emptyState
                    } else {
                        if let pending = viewModel.pendingSearch {
                            historyRow(
                                title: pending.buttonTitle,
                                subtitle: "In progress…",
                                isPending: true,
                                action: {}
                            )
                        }

                        ForEach(viewModel.searchHistory) { entry in
                            historyRow(
                                title: entry.buttonTitle,
                                subtitle: historySubtitle(entry),
                                isPending: false
                            ) {
                                viewModel.applyHistory(entry)
                                dismiss()
                            }
                            .platformHelp(LeadFormatting.historyTooltip(entry))
                        }
                    }
                }
                .padding(18)
            }
            .background(LeadForgeTheme.appBackground)
            .navigationTitle("Search History")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 420)
        #endif
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("No search history yet")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(LeadForgeTheme.bodyText)
            Text("Run a search from LeadFinder to build history.")
                .font(.subheadline)
                .foregroundStyle(LeadForgeTheme.mutedText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(LeadForgeTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
        )
    }

    private func historyRow(
        title: String,
        subtitle: String,
        isPending: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(LeadForgeTheme.bodyText)
                        .multilineTextAlignment(.leading)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(isPending ? LeadForgeTheme.focusBorder : LeadForgeTheme.mutedText)
                }
                Spacer()
                if !isPending {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.caption)
                        .foregroundStyle(LeadForgeTheme.sectionTitle)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(LeadForgeTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isPending)
    }

    private func historySubtitle(_ entry: SearchHistoryEntry) -> String {
        let source = entry.useSampleData ? "Sample data" : "Google Places"
        let statusLabel: String = {
            switch entry.status {
            case .completed: return "completed"
            case .failed: return "failed"
            case .queued: return "queued"
            case .running: return "running"
            }
        }()
        if entry.status == .failed, let error = entry.errorMessage, !error.isEmpty {
            return "\(statusLabel) · \(error)"
        }
        return "\(entry.resultCount) results · \(source) · \(statusLabel)"
    }
}
