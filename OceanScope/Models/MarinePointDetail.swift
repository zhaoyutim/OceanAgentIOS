import Foundation

struct MarinePointDetail: Codable, Identifiable, Hashable {
    let point: OceanGridPoint
    let riskSummary: RiskSummary
    let trendSeries: [TrendSeries]

    var id: UUID { point.id }
}
