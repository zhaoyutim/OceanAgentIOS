import Charts
import SwiftUI

struct TimeSeriesChartCard: View {
    let series: TrendSeries
    let measurementSystem: MeasurementSystem

    var body: some View {
        DashboardCard(title: series.title, subtitle: latestValueText) {
            Chart(series.points) { point in
                LineMark(
                    x: .value("Date", point.timestamp),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(Color(hex: series.colorHex))
                .lineStyle(.init(lineWidth: 2.5))

                AreaMark(
                    x: .value("Date", point.timestamp),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(hex: series.colorHex).opacity(0.34),
                            Color(hex: series.colorHex).opacity(0.04)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            .frame(height: 180)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 2)) { value in
                    AxisGridLine(stroke: .init(lineWidth: 0.5))
                        .foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel {
                        if let date = value.as(Date.self) {
                            Text(date, format: .dateTime.weekday(.narrow))
                        }
                    }
                    .foregroundStyle(.white.opacity(0.68))
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) {
                    AxisGridLine(stroke: .init(lineWidth: 0.5))
                        .foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel()
                        .foregroundStyle(.white.opacity(0.68))
                }
            }
            .chartLegend(.hidden)
        }
    }

    private var latestValueText: String {
        guard let latest = series.points.last else { return "No trend available" }
        return UnitFormatter.string(
            for: latest.value,
            unit: series.unitKind,
            style: measurementSystem,
            precision: series.precision
        )
    }
}
