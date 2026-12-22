import SwiftUI

@main
struct LeadForgeApp: App {
    @State private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .preferredColorScheme(.dark)
                .task {
                    await viewModel.loadOnLaunch()
                }
        }
        #if os(macOS)
        .windowStyle(.automatic)
        .defaultSize(width: 1480, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandMenu("Search") {
                Button("Run Search") {
                    Task { await viewModel.runSearch() }
                }
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(viewModel.isSearching)

                Button("Refresh Leads") {
                    Task { await viewModel.refreshLeads() }
                }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(viewModel.isSearching || viewModel.isLoading)
            }
        }
        #endif
    }
}
