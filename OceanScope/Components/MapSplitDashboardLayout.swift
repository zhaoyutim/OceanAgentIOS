import SwiftUI

struct MapSplitDashboardLayout<MapContent: View, BottomContent: View>: View {
    let mapHeightRatio: CGFloat
    let mapContent: MapContent
    let bottomContent: BottomContent

    init(
        mapHeightRatio: CGFloat = 0.8,
        @ViewBuilder mapContent: () -> MapContent,
        @ViewBuilder bottomContent: () -> BottomContent
    ) {
        self.mapHeightRatio = mapHeightRatio
        self.mapContent = mapContent()
        self.bottomContent = bottomContent()
    }

    var body: some View {
        GeometryReader { geometry in
            let mapHeight = max(geometry.size.height * mapHeightRatio, 320)
            let bottomHeight = max(geometry.size.height - mapHeight + geometry.safeAreaInsets.bottom, 160)

            VStack(spacing: 0) {
                mapContent
                    .frame(maxWidth: .infinity)
                    .frame(height: mapHeight)
                    .clipped()
                    .overlay(alignment: .bottom) {
                        LinearGradient(
                            colors: [
                                .clear,
                                Color.black.opacity(0.22)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 92)
                        .allowsHitTesting(false)
                    }

                BottomDashboardSheet(bottomInset: geometry.safeAreaInsets.bottom) {
                    bottomContent
                }
                .frame(maxWidth: .infinity)
                .frame(height: bottomHeight)
                .padding(.top, -18)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(ScreenBackground())
        }
    }
}

private struct BottomDashboardSheet<Content: View>: View {
    let bottomInset: CGFloat
    let content: Content

    init(bottomInset: CGFloat, @ViewBuilder content: () -> Content) {
        self.bottomInset = bottomInset
        self.content = content()
    }

    var body: some View {
        ZStack(alignment: .top) {
            UnevenRoundedRectangle(
                cornerRadii: .init(
                    topLeading: 30,
                    bottomLeading: 0,
                    bottomTrailing: 0,
                    topTrailing: 30
                ),
                style: .continuous
            )
            .fill(AppTheme.panelBackground.opacity(0.98))
            .overlay(
                UnevenRoundedRectangle(
                    cornerRadii: .init(
                        topLeading: 30,
                        bottomLeading: 0,
                        bottomTrailing: 0,
                        topTrailing: 30
                    ),
                    style: .continuous
                )
                .stroke(.white.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.28), radius: 18, x: 0, y: -2)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    Capsule(style: .continuous)
                        .fill(.white.opacity(0.28))
                        .frame(width: 46, height: 5)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 2)

                    content

                    Color.clear
                        .frame(height: max(bottomInset, 18))
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 16)
            }
        }
    }
}
