import SwiftUI

struct LayerLegendScreen: View {
    let title: String
    let presentation: LayerPresentation
    let note: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        DashboardCard(title: presentation.title, subtitle: presentation.subtitle) {
                            GradientLegendBar(configuration: presentation.legend)
                            Text(note)
                                .foregroundStyle(.white.opacity(0.74))
                                .font(.subheadline)
                        }

                        DashboardCard(title: "Legend Stops", subtitle: "Operational reading guide") {
                            ForEach(presentation.legend.items) { item in
                                HStack {
                                    Circle()
                                        .fill(Color(hex: item.colorHex))
                                        .frame(width: 12, height: 12)
                                    Text(item.label)
                                        .foregroundStyle(.white)
                                    Spacer()
                                    Text(UnitFormatter.string(for: item.value, unit: presentation.unit, style: .metric, precision: presentation.precision))
                                        .foregroundStyle(.white.opacity(0.74))
                                }
                                .font(.subheadline)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
