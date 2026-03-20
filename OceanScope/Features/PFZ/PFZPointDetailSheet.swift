import SwiftUI

struct PFZPointDetailSheet: View {
    let detail: PFZPointDetail
    let measurementSystem: MeasurementSystem
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    DashboardCard(title: detail.point.label ?? "Selected PFZ Cell", subtitle: detail.point.coordinateLabel) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Demo PFZ Score")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.68))
                                Text("\(Int(detail.demoScore.rounded()))")
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                            }

                            Spacer()

                            FavoriteActionButton(isFavorite: isFavorite, action: onToggleFavorite)
                        }
                    }

                    DashboardCard(title: "Variable Values", subtitle: "Selected grid-cell conditions") {
                        ForEach(PFZLayerType.allCases, id: \.self) { layer in
                            if layer == .pfzScore {
                                MetricRow(label: layer.presentation.title, value: UnitFormatter.string(for: detail.demoScore, unit: .score, style: measurementSystem, precision: 0), emphasized: true)
                            } else if let value = detail.point.value(for: layer) {
                                MetricRow(label: layer.presentation.title, value: layer.formattedValue(value, style: measurementSystem))
                            }
                        }
                    }

                    DashboardCard(title: "Formula Breakdown", subtitle: "Transparent client-side weighting") {
                        ForEach(detail.factors) { factor in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(factor.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Spacer()
                                    Text("\(Int((factor.weight * 100).rounded()))%")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(AppTheme.accent)
                                }

                                ProgressView(value: factor.normalizedValue)
                                    .tint(AppTheme.accent)

                                Text(factor.explanation)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.72))
                            }
                            .padding(.vertical, 6)
                        }
                    }

                    ForEach(detail.trendSeries) { series in
                        TimeSeriesChartCard(series: series, measurementSystem: measurementSystem)
                    }
                }
                .padding()
            }
            .navigationTitle("PFZ Cell")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
