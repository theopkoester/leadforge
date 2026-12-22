import SwiftUI

struct LeadFinderOverlay<Content: View>: View {
    @Binding var isPresented: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            isPresented = false
                        }
                    }

                content()
                    .frame(width: panelWidth(for: geometry.size.width))
                    .frame(maxHeight: .infinity)
                    .background(LeadForgeTheme.sidebarBackground)
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 0,
                            bottomLeadingRadius: 0,
                            bottomTrailingRadius: 20,
                            topTrailingRadius: 20
                        )
                    )
                    .shadow(color: .black.opacity(0.45), radius: 32, x: 12, y: 0)
                    .padding(.vertical, 12)
                    .padding(.trailing, 12)
            }
        }
        .ignoresSafeArea()
        .transition(.move(edge: .leading).combined(with: .opacity))
        .zIndex(10)
    }

    private func panelWidth(for screenWidth: CGFloat) -> CGFloat {
        min(max(screenWidth * 0.44, 380), 500)
    }
}
