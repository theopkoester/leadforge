import SwiftUI

struct SectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(LeadForgeTheme.primaryText)

            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(LeadForgeTheme.cardBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
                )
        )
    }
}

struct PlaceholderSectionCard: View {
    let title: String
    let text: String

    var body: some View {
        SectionCard(title: title) {
            Text(text)
                .font(.body)
                .foregroundStyle(LeadForgeTheme.mutedText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
