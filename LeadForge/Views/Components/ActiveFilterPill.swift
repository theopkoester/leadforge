import SwiftUI

struct ActiveFilterPill: View {
    let label: String
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.caption.weight(.semibold))
                .lineLimit(1)

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove \(label) filter")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .foregroundStyle(LeadForgeTheme.bodyText)
        .background(LeadForgeTheme.inputBackground)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(LeadForgeTheme.focusBorder.opacity(0.55), lineWidth: 1)
        )
    }
}

struct ActiveFilterPillsRow: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        let tokens = viewModel.filters.activeInboxFilterTokens
        if !tokens.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(tokens) { token in
                        ActiveFilterPill(label: viewModel.filters.label(for: token)) {
                            var updated = viewModel.filters
                            updated.clear(token)
                            viewModel.filters = updated
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}
