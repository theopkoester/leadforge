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
    static let appBackground = Color.crm(light: (0.961, 0.961, 0.965), dark: (0.110, 0.110, 0.118))
    static let panelBackground = Color.crm(light: (1.000, 1.000, 1.000), dark: (0.145, 0.145, 0.153))
    static let sidebarBackground = Color.crm(light: (0.945, 0.945, 0.949), dark: (0.122, 0.122, 0.129))
    static let cardBackground = Color.crm(light: (0.973, 0.973, 0.976), dark: (0.176, 0.176, 0.184))
    static let listBackground = Color.crm(light: (0.980, 0.980, 0.984), dark: (0.129, 0.129, 0.137))
    static let cardBorder = Color.crm(light: (0.878, 0.878, 0.890), dark: (0.255, 0.255, 0.267))
    static let hairline = Color.crm(light: (0.910, 0.910, 0.918), dark: (0.220, 0.220, 0.231))
    static let inputBackground = Color.crm(light: (0.961, 0.961, 0.965), dark: (0.196, 0.196, 0.204))
    static let inputBorder = Color.crm(light: (0.820, 0.820, 0.835), dark: (0.290, 0.290, 0.302))
    static let focusBorder = Color.crm(light: (0.145, 0.388, 0.922), dark: (0.392, 0.584, 0.980))
    static let primaryText = Color.crm(light: (0.090, 0.090, 0.098), dark: (0.965, 0.965, 0.969))
    static let bodyText = Color.crm(light: (0.161, 0.161, 0.173), dark: (0.886, 0.886, 0.894))
    static let mutedText = Color.crm(light: (0.420, 0.420, 0.439), dark: (0.620, 0.620, 0.639))
    static let fieldLabel = Color.crm(light: (0.420, 0.420, 0.439), dark: (0.620, 0.620, 0.639))
    static let sectionTitle = Color.crm(light: (0.455, 0.455, 0.475), dark: (0.580, 0.580, 0.600))
    static let primaryButton = Color(red: 0.145, green: 0.388, blue: 0.922)
    static let callButton = Color(red: 0.176, green: 0.620, blue: 0.345)
    static let dangerButton = Color(red: 0.737, green: 0.196, blue: 0.196)
    static let selectedAccent = Color.crm(light: (0.145, 0.388, 0.922), dark: (0.392, 0.584, 0.980))
    static let selectedCardBorder = selectedAccent
    static let selectedRowFill = Color.crm(light: (0.145, 0.388, 0.922), dark: (0.255, 0.435, 0.890))

    static let radiusSmall: CGFloat = 8
    static let radiusMedium: CGFloat = 10
    static let radiusLarge: CGFloat = 12
    static let sidebarWidth: CGFloat = 210
    static let listWidth: CGFloat = 330
    static let workspaceMaxWidth: CGFloat = 820
    static let dialerMaxWidth: CGFloat = 1100

    static func badgeBackground(_ variant: BadgeVariant) -> Color {
        switch variant {
        case .danger: return Color.crm(light: (0.996, 0.910, 0.910), dark: (0.420, 0.145, 0.145))
        case .warning: return Color.crm(light: (0.996, 0.953, 0.820), dark: (0.420, 0.275, 0.090))
        case .success: return Color.crm(light: (0.835, 0.961, 0.882), dark: (0.090, 0.290, 0.180))
        case .score: return Color.crm(light: (0.875, 0.918, 0.996), dark: (0.145, 0.220, 0.420))
        case .neutral: return Color.crm(light: (0.925, 0.925, 0.933), dark: (0.255, 0.255, 0.267))
        }
    }

    static func badgeForeground(_ variant: BadgeVariant) -> Color {
        switch variant {
        case .danger: return Color.crm(light: (0.620, 0.125, 0.125), dark: (0.996, 0.820, 0.820))
        case .warning: return Color.crm(light: (0.545, 0.275, 0.055), dark: (0.992, 0.890, 0.620))
        case .success: return Color.crm(light: (0.055, 0.400, 0.235), dark: (0.710, 0.945, 0.820))
        case .score: return Color.crm(light: (0.118, 0.227, 0.541), dark: (0.780, 0.860, 0.996))
        case .neutral: return Color.crm(light: (0.290, 0.290, 0.310), dark: (0.820, 0.820, 0.835))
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
            .clipShape(RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall))
            .overlay(
                RoundedRectangle(cornerRadius: LeadForgeTheme.radiusSmall)
                    .stroke(LeadForgeTheme.inputBorder.opacity(0.7), lineWidth: 1)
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
