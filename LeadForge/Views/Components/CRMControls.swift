import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    var wide: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: wide ? 16 : 14, weight: .semibold))
            .frame(maxWidth: wide ? .infinity : nil)
            .padding(.horizontal, wide ? 18 : 14)
            .padding(.vertical, wide ? 12 : 8)
            .background(LeadForgeTheme.primaryButton.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: wide ? 10 : LeadForgeTheme.radiusSmall))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var fillsWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(LeadForgeTheme.inputBackground.opacity(configuration.isPressed ? 0.85 : 1))
            .foregroundStyle(LeadForgeTheme.bodyText)
            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
    }
}

struct DialerLinkButtonStyle: ButtonStyle {
    var emphasized: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 34)
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .background(
                (emphasized ? LeadForgeTheme.cardBackground : LeadForgeTheme.inputBackground)
                    .opacity(configuration.isPressed ? 0.85 : 1)
            )
            .foregroundStyle(emphasized ? LeadForgeTheme.primaryText : LeadForgeTheme.mutedText)
            .overlay(
                RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
    }
}

struct CallButtonStyle: ButtonStyle {
    var large: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        CallButtonLabel(configuration: configuration, large: large)
    }
}

private struct CallButtonLabel: View {
    @Environment(\.isEnabled) private var isEnabled
    let configuration: ButtonStyleConfiguration
    var large: Bool

    var body: some View {
        configuration.label
            .font(.system(size: large ? 20 : 14, weight: .semibold))
            .frame(maxWidth: large ? .infinity : nil)
            .padding(.horizontal, large ? 28 : 14)
            .padding(.vertical, large ? 14 : 8)
            .background(
                LeadForgeTheme.callButton
                    .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            )
            .foregroundStyle(.white.opacity(isEnabled ? 1 : 0.7))
            .clipShape(RoundedRectangle(cornerRadius: large ? 10 : 8))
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
            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
    }
}

struct OutcomeButton: View {
    let outcome: CallOutcome
    var shortcut: Int? = nil
    var isSelected: Bool
    var prominent: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ViewThatFits(in: .horizontal) {
                outcomeLabel(stacked: false)
                outcomeLabel(stacked: true)
            }
            .font(.system(size: prominent ? 16 : 14, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: prominent ? 60 : 44, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, prominent ? 8 : 4)
            .background(isSelected ? LeadForgeTheme.selectedAccent : LeadForgeTheme.cardBackground)
            .foregroundStyle(isSelected ? Color.white : LeadForgeTheme.bodyText)
            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusMedium))
            .overlay(
                RoundedRectangle(cornerRadius: LeadForgeTheme.radiusMedium)
                    .stroke(isSelected ? LeadForgeTheme.selectedAccent : LeadForgeTheme.inputBorder, lineWidth: isSelected ? 0 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func outcomeLabel(stacked: Bool) -> some View {
        if stacked {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: outcome.systemImage)
                        .font(.system(size: prominent ? 16 : 14, weight: .semibold))
                    Spacer(minLength: 4)
                    shortcutBadge
                }
                Text(outcome.rawValue)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            HStack(spacing: 8) {
                Image(systemName: outcome.systemImage)
                    .font(.system(size: prominent ? 17 : 14, weight: .semibold))
                Text(outcome.rawValue)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 4)
                shortcutBadge
            }
        }
    }

    @ViewBuilder
    private var shortcutBadge: some View {
        if let shortcut {
            Text("\(shortcut)")
                .font(.system(size: 13, weight: .bold).monospacedDigit())
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(isSelected ? Color.white.opacity(0.22) : Color.primary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
    }
}

struct CompactStatusChip: View {
    let text: String
    let variant: BadgeVariant

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(LeadForgeTheme.badgeForeground(variant))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(LeadForgeTheme.badgeBackground(variant))
            .clipShape(Capsule())
    }
}
