import SwiftUI

struct PFZScoreExplanationView: View {
    let factors: [ScoreFactor]

    var body: some View {
        DashboardCard(title: "Demo PFZ Score", subtitle: "Weighted client-side suitability model") {
            Text("This demo score is intentionally transparent so the UI can ship before a server-side habitat model is finalized.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.76))

            ForEach(factors) { factor in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(factor.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        Text(factor.explanation)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }

                    Spacer()

                    Text("\(Int((factor.weight * 100).rounded()))%")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.accent)
                }
                .padding(.vertical, 4)
            }
        }
    }
}
