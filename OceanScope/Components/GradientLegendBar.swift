import SwiftUI

struct GradientLegendBar: View {
    let configuration: MapLegendConfiguration

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LinearGradient(colors: configuration.colors, startPoint: .leading, endPoint: .trailing)
                .frame(height: 10)
                .clipShape(Capsule())

            HStack {
                Text(configuration.lowLabel)
                Spacer()
                Text(configuration.highLabel)
            }
            .font(.caption)
            .foregroundStyle(.white.opacity(0.74))

            HStack {
                ForEach(configuration.items) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.label)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                    if item.id != configuration.items.last?.id {
                        Spacer()
                    }
                }
            }
        }
    }
}
