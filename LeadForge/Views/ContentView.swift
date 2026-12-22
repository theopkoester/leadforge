import SwiftUI

struct ContentView: View {
    @Bindable var viewModel: AppViewModel

    #if os(iOS)
    @State private var columnVisibility: NavigationSplitViewVisibility = .doubleColumn
    @State private var showLeadFinder = false
    #endif

    var body: some View {
        #if os(iOS)
        iosLayout
        #else
        macLayout
        #endif
    }

    #if os(iOS)
    private var iosLayout: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            LeadInboxView(
                viewModel: viewModel,
                columnVisibility: $columnVisibility,
                showLeadFinder: $showLeadFinder
            )
        } detail: {
            LeadWorkspaceView(
                viewModel: viewModel,
                columnVisibility: $columnVisibility,
                showLeadFinder: $showLeadFinder
            )
        }
        .navigationSplitViewStyle(.balanced)
        .overlay {
            if showLeadFinder {
                LeadFinderOverlay(isPresented: $showLeadFinder) {
                    LeadFinderView(
                        viewModel: viewModel,
                        presentation: .overlay,
                        onDismiss: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showLeadFinder = false
                            }
                        }
                    )
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showLeadFinder)
        .background(LeadForgeTheme.appBackground)
        .overlay { loadingOverlay }
        .overlay(alignment: .top) { errorBanner }
        .alert("Missing Search Criteria", isPresented: $viewModel.showSearchValidationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Enter business type, city, and state.")
        }
        .alert("Search Limit", isPresented: $viewModel.showSearchLimitAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The API accepts a maximum of 100 results per search. Your limit was adjusted.")
        }
    }
    #endif

    #if os(macOS)
    private var macLayout: some View {
        NavigationSplitView {
            LeadFinderView(viewModel: viewModel, presentation: .sidebar)
                .navigationSplitViewColumnWidth(min: 260, ideal: 296, max: 320)
        } content: {
            LeadInboxView(viewModel: viewModel)
                .navigationSplitViewColumnWidth(min: 360, ideal: 420, max: 520)
        } detail: {
            LeadWorkspaceView(viewModel: viewModel)
                .navigationSplitViewColumnWidth(min: 480, ideal: 700)
        }
        .frame(minWidth: 1300, minHeight: 720)
        .toolbar {
            ToolbarItem(placement: .status) {
                statusLabel
            }
        }
        .background(LeadForgeTheme.appBackground)
        .overlay { loadingOverlay }
        .overlay(alignment: .top) { errorBanner }
        .alert("Missing Search Criteria", isPresented: $viewModel.showSearchValidationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Enter business type, city, and state.")
        }
        .alert("Search Limit", isPresented: $viewModel.showSearchLimitAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The API accepts a maximum of 100 results per search. Your limit was adjusted.")
        }
    }
    #endif

    private var statusLabel: some View {
        Text(viewModel.statusMessage)
            .font(.caption)
            .foregroundStyle(LeadForgeTheme.mutedText)
            .lineLimit(1)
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
                Color.black.opacity(0.35).ignoresSafeArea()
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Loading leads…")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LeadForgeTheme.primaryText)
                }
                .padding(20)
                .background(LeadForgeTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(LeadForgeTheme.cardBorder, lineWidth: 1)
                )
            }
        }
    }
}

#Preview {
    ContentView(viewModel: AppViewModel.preview())
        .preferredColorScheme(.dark)
}
