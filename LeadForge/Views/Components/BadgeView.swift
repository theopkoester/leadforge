import SwiftUI

struct BadgeView: View {
    let text: String
    let variant: BadgeVariant

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(LeadForgeTheme.badgeForeground(variant))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(LeadForgeTheme.badgeBackground(variant))
            )
    }
}
