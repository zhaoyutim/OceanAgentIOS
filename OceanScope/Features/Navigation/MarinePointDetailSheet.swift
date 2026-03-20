import SwiftUI

struct MarinePointDetailSheet: View {
    let detail: MarinePointDetail
    let measurementSystem: MeasurementSystem
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    DashboardCard(title: detail.point.label ?? "Selected Marine Cell", subtitle: detail.point.coordinateLabel) {
                        HStack {
                            RiskBadge(summary: detail.riskSummary)
                            Spacer()
                            FavoriteActionButton(isFavorite: isFavorite, action: onToggleFavorite)
                        }
                    }

                    DashboardCard(title: "Layer Values", subtitle: "Operational conditions at this point") {
                        ForEach(MarineLayerType.allCases, id: \.self) { layer in
                            if layer == .navigationRisk {
                                MetricRow(label: layer.presentation.title, value: UnitFormatter.string(for: Double(detail.riskSummary.score), unit: .score, style: measurementSystem, precision: 0), emphasized: true)
                            } else if let value = detail.point.value(for: layer) {
                                MetricRow(label: layer.presentation.title, value: layer.formattedValue(value, style: measurementSystem))
                            }
                        }
                    }

                    DashboardCard(title: "Risk Drivers", subtitle: detail.riskSummary.headline) {
                        ForEach(detail.riskSummary.factors, id: \.self) { factor in
                            Text("• \(factor)")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.76))
                        }
                    }

                    ForEach(detail.trendSeries) { series in
                        TimeSeriesChartCard(series: series, measurementSystem: measurementSystem)
                    }
                }
                .padding()
            }
            .navigationTitle("Marine Cell")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
