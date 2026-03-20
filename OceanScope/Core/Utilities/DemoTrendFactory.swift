import Foundation

enum DemoTrendFactory {
    static func series(
        title: String,
        unitKind: LayerUnitKind,
        colorHex: String,
        baseValue: Double,
        amplitude: Double,
        date: Date,
        precision: Int
    ) -> TrendSeries {
        let calendar = Calendar.current
        let points = (0..<7).map { index -> TrendPoint in
            let dayOffset = index - 6
            let timestamp = calendar.date(byAdding: .day, value: dayOffset, to: date.startOfDay) ?? date
            let wave = sin(Double(index) * 0.72) * amplitude
            let drift = cos(Double(index) * 0.31) * (amplitude * 0.28)
            return TrendPoint(timestamp: timestamp, value: max(baseValue + wave + drift, 0))
        }

        return TrendSeries(
            title: title,
            unitKind: unitKind,
            colorHex: colorHex,
            precision: precision,
            points: points
        )
    }
}
