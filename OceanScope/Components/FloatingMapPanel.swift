import SwiftUI

struct FloatingMapPanel<Content: View>: View {
    let title: String?
    let subtitle: String?
    let content: Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if title != nil || subtitle != nil {
                VStack(alignment: .leading, spacing: 4) {
                    if let title {
                        Text(title)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)
                    }

                    if let subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.74))
                    }
                }
            }

            content
        }
        .padding(16)
        .floatingMapPanelStyle()
    }
}

struct FloatingMetricWidget: View {
    let title: String
    let value: String
    let caption: String?

    init(title: String, value: String, caption: String? = nil) {
        self.title = title
        self.value = value
        self.caption = caption
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.66))

            Text(value)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            if let caption {
                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
        .frame(width: 148, alignment: .leading)
        .padding(14)
        .floatingMapPanelStyle(cornerRadius: 22)
    }
}

struct FloatingActionChip: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.black.opacity(0.26))
                    .overlay(Capsule(style: .continuous).fill(.ultraThinMaterial))
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(.white.opacity(0.14), lineWidth: 1)
            )
    }
}

struct FloatingSectionTogglePanel: View {
    let title: String
    let subtitle: String
    let collapsedSummary: String
    let isCollapsed: Bool
    let action: () -> Void

    var body: some View {
        FloatingMapPanel {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(isCollapsed ? collapsedSummary : subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.74))
                }

                Spacer()

                Button(action: action) {
                    FloatingActionChip(
                        title: isCollapsed ? "Show" : "Hide",
                        systemImage: isCollapsed ? "plus.circle.fill" : "minus.circle.fill"
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct FloatingMapPanelModifier: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color.black.opacity(0.24))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(.white.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.26), radius: 16, x: 0, y: 10)
    }
}

extension View {
    func floatingMapPanelStyle(cornerRadius: CGFloat = 26) -> some View {
        modifier(FloatingMapPanelModifier(cornerRadius: cornerRadius))
    }
}
