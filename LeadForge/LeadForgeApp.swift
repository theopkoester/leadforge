import SwiftUI

@main
struct LeadForgeApp: App {
    @State private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .task {
                    await viewModel.loadOnLaunch()
                }
        }
        #if os(macOS)
        .windowStyle(.automatic)
        .defaultSize(width: 1480, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandMenu("Go") {
                Button("Today") { viewModel.destination = .today }
                    .keyboardShortcut("1", modifiers: .command)
                Button("Lead Inbox") { viewModel.destination = .inbox }
                    .keyboardShortcut("2", modifiers: .command)
                Button("Call Queue") { viewModel.destination = .callQueue }
                    .keyboardShortcut("3", modifiers: .command)
                Button("Sales Pipeline") { viewModel.destination = .pipeline }
                    .keyboardShortcut("4", modifiers: .command)
                Button("Find Leads") { viewModel.destination = .findLeads }
                    .keyboardShortcut("5", modifiers: .command)
                Button("Search History") { viewModel.destination = .searchHistory }
                    .keyboardShortcut("6", modifiers: .command)
            }

            CommandMenu("Search") {
                Button("Run Search") {
                    viewModel.destination = .findLeads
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
