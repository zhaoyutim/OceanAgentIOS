import SwiftUI

enum AppTheme {
    static let accent = Color(hex: "4BC6E6")
    static let cardBackground = Color(hex: "122538")
    static let secondaryCardBackground = Color(hex: "17324B")
    static let panelBackground = Color(hex: "0D1B2A")
    static let border = Color.white.opacity(0.08)
    static let shadow = Color.black.opacity(0.22)
    static let success = Color(hex: "4FD4A3")
    static let warning = Color(hex: "F4C56A")
    static let danger = Color(hex: "FF6B6B")
    static let info = Color(hex: "78B6FF")

    static let screenGradient = LinearGradient(
        colors: [
            Color(hex: "08111D"),
            Color(hex: "0C2031"),
            Color(hex: "102A3F")
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let haloGradient = RadialGradient(
        colors: [
            Color(hex: "1B728E").opacity(0.32),
            .clear
        ],
        center: .topTrailing,
        startRadius: 40,
        endRadius: 360
    )
}

struct AppCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(AppTheme.cardBackground.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(AppTheme.border, lineWidth: 1)
                    )
            )
            .shadow(color: AppTheme.shadow, radius: 16, x: 0, y: 10)
    }
}

extension View {
    func appCard() -> some View {
        modifier(AppCardModifier())
    }
}
