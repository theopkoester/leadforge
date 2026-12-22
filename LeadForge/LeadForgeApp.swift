import SwiftUI
#if os(macOS)
import AppKit
#endif

@main
struct LeadForgeApp: App {
    @State private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .task {
                    applyLaunchDestinationIfNeeded()
                    await viewModel.loadOnLaunch()
                    applyLaunchDestinationIfNeeded()
                    await captureLaunchScreenshotIfNeeded()
                }
        }
        #if os(macOS)
        .windowStyle(.automatic)
        .defaultSize(width: 1440, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandMenu("Go") {
                Button("Lead Inbox") { viewModel.destination = .inbox }
                    .keyboardShortcut("1", modifiers: .command)
                Button("Power Dialer") { viewModel.destination = .powerDialer }
                    .keyboardShortcut("2", modifiers: .command)
                Button("Find Leads") { viewModel.destination = .findLeads }
                    .keyboardShortcut("3", modifiers: .command)
                Button("Search History") { viewModel.destination = .searchHistory }
                    .keyboardShortcut("4", modifiers: .command)
            }

            CommandMenu("Search") {
                Button("Run Search") {
                    viewModel.destination = .findLeads
                    Task { await viewModel.runSearch() }
                }
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(viewModel.isSearching || viewModel.destination == .powerDialer)

                Button("Refresh Leads") {
                    Task { await viewModel.refreshLeads() }
                }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(viewModel.isSearching || viewModel.isLoading)
            }
        }
        #endif
    }

    private func applyLaunchDestinationIfNeeded() {
        #if DEBUG
        let raw = ProcessInfo.processInfo.environment["LEADFORGE_START_DESTINATION"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDestination" }).dropFirst().first
        guard let raw, let destination = CRMDestination(rawValue: raw) else { return }
        viewModel.destination = destination
        if destination == .powerDialer {
            applyLaunchDialerFiltersIfNeeded()
            viewModel.startDialerSessionIfNeeded()
        }
        #endif
    }

    private func applyLaunchDialerFiltersIfNeeded() {
        #if DEBUG
        let raw = ProcessInfo.processInfo.environment["LEADFORGE_DIALER_FILTERS"]
            ?? CommandLine.arguments.drop(while: { $0 != "-LeadForgeDialerFilters" }).dropFirst().first
        guard raw == "1" else { return }
        var filters = LeadFilters()
        filters.contacted = false
        filters.websiteType = .missing
        viewModel.setFilters(filters, for: .dialer)
        #endif
    }

    private func captureLaunchScreenshotIfNeeded() async {
        #if DEBUG
        guard let path = ProcessInfo.processInfo.environment["LEADFORGE_SCREENSHOT_PATH"], !path.isEmpty else { return }
        try? await Task.sleep(for: .seconds(3.0))
        #if os(macOS)
        guard let window = NSApp.windows.first(where: { $0.isVisible }) ?? NSApp.keyWindow,
              let view = window.contentView else { return }
        let bounds = view.bounds
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        view.cacheDisplay(in: bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
        try? await Task.sleep(for: .milliseconds(300))
        NSApp.terminate(nil)
        #endif
        #endif
    }
}
