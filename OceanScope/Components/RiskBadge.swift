import SwiftUI

struct RiskBadge: View {
    let summary: RiskSummary
    @State private var animate = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: summary.level.systemImage)
            Text(summary.level.title)
                .fontWeight(.semibold)
            Text("\(summary.score)")
                .font(.caption.weight(.bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.white.opacity(0.14), in: Capsule())
        }
        .font(.subheadline)
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(summary.level.color.opacity(0.88), in: Capsule())
        .scaleEffect(animate ? 1.03 : 0.98)
        .shadow(color: summary.level.color.opacity(0.35), radius: 16, x: 0, y: 8)
        .onAppear {
            guard summary.level == .high || summary.level == .severe else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}
