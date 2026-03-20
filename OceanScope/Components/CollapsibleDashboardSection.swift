import SwiftUI

struct CollapsibleDashboardSection<Content: View>: View {
    let title: String
    let subtitle: String
    let collapsedSummary: String
    let isCollapsed: Bool
    let content: Content
    let toggle: () -> Void

    init(
        title: String,
        subtitle: String,
        collapsedSummary: String,
        isCollapsed: Bool,
        toggle: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.collapsedSummary = collapsedSummary
        self.isCollapsed = isCollapsed
        self.content = content()
        self.toggle = toggle
    }

    var body: some View {
        DashboardCard(title: title, subtitle: isCollapsed ? collapsedSummary : subtitle) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Spacer()

                    Button(action: toggle) {
                        FloatingActionChip(
                            title: isCollapsed ? "Show" : "Hide",
                            systemImage: isCollapsed ? "plus.circle.fill" : "minus.circle.fill"
                        )
                    }
                    .buttonStyle(.plain)
                }

                if !isCollapsed {
                    content
                }
            }
        }
    }
}
