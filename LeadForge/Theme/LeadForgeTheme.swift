import SwiftUI

enum BadgeVariant: Sendable {
    case danger
    case warning
    case success
    case score
    case neutral
}

enum LeadForgeTheme {
    static let appBackground = Color(red: 0.043, green: 0.067, blue: 0.125)       // #0b1120
    static let panelBackground = Color(red: 0.059, green: 0.090, blue: 0.165)    // #0f172a
    static let sidebarBackground = Color(red: 0.059, green: 0.090, blue: 0.165) // #0f172a
    static let cardBackground = Color(red: 0.067, green: 0.094, blue: 0.153)    // #111827
    static let cardBorder = Color(red: 0.118, green: 0.161, blue: 0.231)         // #1e293b
    static let inputBackground = Color(red: 0.067, green: 0.094, blue: 0.153)
    static let inputBorder = Color(red: 0.141, green: 0.196, blue: 0.267)         // #243244
    static let focusBorder = Color(red: 0.220, green: 0.741, blue: 0.973)        // #38bdf8
    static let primaryText = Color(red: 0.973, green: 0.980, blue: 0.988)         // #f8fafc
    static let bodyText = Color(red: 0.898, green: 0.929, blue: 0.965)           // #e5edf6
    static let mutedText = Color(red: 0.580, green: 0.639, blue: 0.722)         // #94a3b8
    static let fieldLabel = Color(red: 0.580, green: 0.639, blue: 0.722)
    static let sectionTitle = Color(red: 0.392, green: 0.455, blue: 0.545)        // #64748b
    static let primaryButton = Color(red: 0.145, green: 0.388, blue: 0.922)     // #2563eb
    static let dangerButton = Color(red: 0.498, green: 0.114, blue: 0.114)      // #7f1d1d
    static let selectedCardBorder = Color(red: 0.220, green: 0.741, blue: 0.973)

    static func badgeBackground(_ variant: BadgeVariant) -> Color {
        switch variant {
        case .danger: return Color(red: 0.498, green: 0.114, blue: 0.114)
        case .warning: return Color(red: 0.471, green: 0.208, blue: 0.059)
        case .success: return Color(red: 0.024, green: 0.306, blue: 0.231)
        case .score: return Color(red: 0.118, green: 0.227, blue: 0.541)
        case .neutral: return Color(red: 0.200, green: 0.255, blue: 0.333)
        }
    }

    static func badgeForeground(_ variant: BadgeVariant) -> Color {
        switch variant {
        case .danger: return Color(red: 0.996, green: 0.792, blue: 0.792)
        case .warning: return Color(red: 0.992, green: 0.902, blue: 0.541)
        case .success: return Color(red: 0.655, green: 0.953, blue: 0.816)
        case .score: return Color(red: 0.749, green: 0.859, blue: 0.996)
        case .neutral: return Color(red: 0.796, green: 0.835, blue: 0.882)
        }
    }
}

struct LeadForgeTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .textFieldStyle(.plain)
            .font(.body)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(LeadForgeTheme.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
            .foregroundStyle(LeadForgeTheme.bodyText)
    }
}

extension View {
    func leadForgePanelBackground() -> some View {
        background(LeadForgeTheme.panelBackground)
    }

    @ViewBuilder
    func platformHelp(_ text: String) -> some View {
        #if os(macOS)
        help(text)
        #else
        self
        #endif
    }

    @ViewBuilder
    func leadForgeNavigationChrome(background: Color = LeadForgeTheme.appBackground) -> some View {
        #if os(iOS)
        toolbarBackground(background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        #else
        self
        #endif
    }
}
