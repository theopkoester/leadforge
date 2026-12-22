import SwiftUI

struct IPadNavigationToolbar: View {
    @Binding var columnVisibility: NavigationSplitViewVisibility
    @Binding var showLeadFinder: Bool
    var inboxIsVisible: Bool

    var body: some View {
        HStack(spacing: 18) {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    if inboxIsVisible {
                        columnVisibility = .detailOnly
                    } else {
                        columnVisibility = .doubleColumn
                    }
                }
            } label: {
                Image(systemName: "sidebar.left")
                    .imageScale(.medium)
            }
            .accessibilityLabel(inboxIsVisible ? "Hide Lead Inbox" : "Show Lead Inbox")

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showLeadFinder = true
                }
            } label: {
                Image(systemName: "magnifyingglass")
                    .imageScale(.medium)
            }
            .accessibilityLabel("Open LeadFinder")
        }
    }
}
