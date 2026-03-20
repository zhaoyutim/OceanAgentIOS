import SwiftUI

struct MetricRow: View {
    let label: String
    let value: String
    var emphasized = false

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.white.opacity(0.72))
            Spacer()
            Text(value)
                .fontWeight(emphasized ? .bold : .medium)
                .foregroundStyle(.white)
        }
        .font(.subheadline)
    }
}
