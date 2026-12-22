import Foundation
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AppKit)
import AppKit
#endif

enum PlatformClipboard {
    static func copy(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

@MainActor
enum PlatformURL {
    static func open(_ url: URL) {
        #if os(iOS)
        UIApplication.shared.open(url)
        #elseif os(macOS)
        NSWorkspace.shared.open(url)
        #endif
    }
}

@MainActor
enum PlatformPhone {
    /// Hands the number to the system Phone app. On a Mac that is signed into the
    /// same Apple ID as an iPhone with Calls from iPhone enabled, Phone places a
    /// cellular call through that iPhone.
    static func placeCall(to rawPhone: String) async -> Bool {
        guard let url = telephoneURL(for: rawPhone) else { return false }
        #if os(iOS)
        return await withCheckedContinuation { continuation in
            UIApplication.shared.open(url) { success in
                continuation.resume(returning: success)
            }
        }
        #elseif os(macOS)
        return NSWorkspace.shared.open(url)
        #else
        return false
        #endif
    }

    static func telephoneURL(for rawPhone: String) -> URL? {
        guard let subscriber = normalizedSubscriber(rawPhone) else { return nil }
        return URL(string: "tel:\(subscriber)")
    }

    /// E.164 when the number is a US 10-digit or 1+10 number, or already has a leading +.
    static func normalizedSubscriber(_ rawPhone: String) -> String? {
        let trimmed = rawPhone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let firstSignificant = trimmed.first { $0.isNumber || $0 == "+" }
        let hasPlus = firstSignificant == "+"
        let digits = trimmed.filter(\.isNumber)
        guard !digits.isEmpty else { return nil }

        if hasPlus {
            return "+\(digits)"
        }
        if digits.count == 10 {
            return "+1\(digits)"
        }
        if digits.count == 11, digits.hasPrefix("1") {
            return "+\(digits)"
        }
        return digits
    }
}
