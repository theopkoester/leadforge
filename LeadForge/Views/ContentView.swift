import SwiftUI

struct ContentView: View {
    @Bindable var viewModel: AppViewModel
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            CRMSidebarView(viewModel: viewModel)
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 280)
        } content: {
            destinationContent
                .navigationSplitViewColumnWidth(min: 320, ideal: 460, max: 720)
        } detail: {
            destinationDetail
        }
        .navigationSplitViewStyle(.balanced)
        .overlay { loadingOverlay }
        .overlay(alignment: .top) { errorBanner }
        .alert("Missing Search Criteria", isPresented: $viewModel.showSearchValidationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Enter business type, city, and state.")
        }
        .onChange(of: viewModel.destination) { _, destination in
            if destination == .archived {
                Task { await viewModel.refreshArchivedLeads() }
            }
        }
    }

    @ViewBuilder
    private var destinationContent: some View {
        switch viewModel.destination {
        case .today:
            TodayView(viewModel: viewModel)
        case .inbox:
            LeadInboxView(viewModel: viewModel)
        case .callQueue:
            CallQueueView(viewModel: viewModel)
        case .pipeline:
            SalesPipelineView(viewModel: viewModel)
        case .findLeads:
            LeadFinderView(viewModel: viewModel)
        case .searchHistory:
            SearchHistoryView(viewModel: viewModel)
        case .archived:
            ArchivedLeadsView(viewModel: viewModel)
        case .settings:
            SettingsView(viewModel: viewModel)
        }
    }

    @ViewBuilder
    private var destinationDetail: some View {
        switch viewModel.destination {
        case .today, .inbox, .callQueue, .pipeline, .archived:
            LeadWorkspaceView(viewModel: viewModel)
        case .findLeads:
            FindLeadsResultsView(viewModel: viewModel)
        case .searchHistory:
            LeadWorkspaceView(viewModel: viewModel)
        case .settings:
            SettingsDetailPlaceholder()
        }
    }

    @ViewBuilder
    private var errorBanner: some View {
        if let error = viewModel.lastError, !error.isEmpty {
            Text(error)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(LeadForgeTheme.dangerButton)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.top, 8)
                .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private var loadingOverlay: some View {
        if viewModel.isLoading {
            ZStack {
                Color.black.opacity(0.2).ignoresSafeArea()
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Loading leads…")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(20)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

private struct SettingsDetailPlaceholder: View {
    var body: some View {
        ContentUnavailableView(
            "LeadForge Settings",
            systemImage: "gearshape",
            description: Text("API, appearance, and usage details are shown in the Settings workspace.")
        )
    }
}

#Preview {
    ContentView(viewModel: AppViewModel.preview())
}
