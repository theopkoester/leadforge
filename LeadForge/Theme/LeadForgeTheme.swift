import SwiftUI
#if canImport(AppKit)
import AppKit
#endif
#if canImport(UIKit)
import UIKit
#endif

enum BadgeVariant: Sendable {
    case danger
    case warning
    case success
    case score
    case neutral
}

enum LeadForgeTheme {
    static let appBackground = Color.crm(light: (0.965, 0.969, 0.976), dark: (0.043, 0.067, 0.125))
    static let panelBackground = Color.crm(light: (1.000, 1.000, 1.000), dark: (0.059, 0.090, 0.165))
    static let sidebarBackground = Color.crm(light: (0.945, 0.949, 0.957), dark: (0.059, 0.090, 0.165))
    static let cardBackground = Color.crm(light: (1.000, 1.000, 1.000), dark: (0.067, 0.094, 0.153))
    static let cardBorder = Color.crm(light: (0.820, 0.847, 0.886), dark: (0.118, 0.161, 0.231))
    static let inputBackground = Color.crm(light: (0.973, 0.976, 0.984), dark: (0.067, 0.094, 0.153))
    static let inputBorder = Color.crm(light: (0.780, 0.812, 0.855), dark: (0.141, 0.196, 0.267))
    static let focusBorder = Color.crm(light: (0.145, 0.388, 0.922), dark: (0.220, 0.741, 0.973))
    static let primaryText = Color.crm(light: (0.067, 0.094, 0.153), dark: (0.973, 0.980, 0.988))
    static let bodyText = Color.crm(light: (0.122, 0.161, 0.216), dark: (0.898, 0.929, 0.965))
    static let mutedText = Color.crm(light: (0.392, 0.455, 0.545), dark: (0.580, 0.639, 0.722))
    static let fieldLabel = Color.crm(light: (0.392, 0.455, 0.545), dark: (0.580, 0.639, 0.722))
    static let sectionTitle = Color.crm(light: (0.392, 0.455, 0.545), dark: (0.392, 0.455, 0.545))
    static let primaryButton = Color(red: 0.145, green: 0.388, blue: 0.922)
    static let dangerButton = Color(red: 0.498, green: 0.114, blue: 0.114)
    static let selectedCardBorder = Color.crm(light: (0.145, 0.388, 0.922), dark: (0.220, 0.741, 0.973))

    static func badgeBackground(_ variant: BadgeVariant) -> Color {
        switch variant {
        case .danger: return Color.crm(light: (0.996, 0.886, 0.886), dark: (0.498, 0.114, 0.114))
        case .warning: return Color.crm(light: (0.996, 0.953, 0.780), dark: (0.471, 0.208, 0.059))
        case .success: return Color.crm(light: (0.820, 0.980, 0.898), dark: (0.024, 0.306, 0.231))
        case .score: return Color.crm(light: (0.859, 0.918, 0.996), dark: (0.118, 0.227, 0.541))
        case .neutral: return Color.crm(light: (0.910, 0.925, 0.945), dark: (0.200, 0.255, 0.333))
        }
    }

    static func badgeForeground(_ variant: BadgeVariant) -> Color {
        switch variant {
        case .danger: return Color.crm(light: (0.600, 0.106, 0.106), dark: (0.996, 0.792, 0.792))
        case .warning: return Color.crm(light: (0.573, 0.251, 0.055), dark: (0.992, 0.902, 0.541))
        case .success: return Color.crm(light: (0.024, 0.373, 0.275), dark: (0.655, 0.953, 0.816))
        case .score: return Color.crm(light: (0.118, 0.227, 0.541), dark: (0.749, 0.859, 0.996))
        case .neutral: return Color.crm(light: (0.255, 0.310, 0.388), dark: (0.796, 0.835, 0.882))
        }
    }
}

struct LeadForgeTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .textFieldStyle(.plain)
            .font(.body)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(LeadForgeTheme.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(LeadForgeTheme.inputBorder, lineWidth: 1)
            )
            .foregroundStyle(LeadForgeTheme.bodyText)
    }
}

extension Color {
    static func crm(
        light: (CGFloat, CGFloat, CGFloat),
        dark: (CGFloat, CGFloat, CGFloat)
    ) -> Color {
        #if os(macOS)
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let rgb = isDark ? dark : light
            return NSColor(calibratedRed: rgb.0, green: rgb.1, blue: rgb.2, alpha: 1)
        }))
        #else
        Color(uiColor: UIColor { trait in
            let rgb = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: 1)
        })
        #endif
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
        #else
        self
        #endif
    }
}
