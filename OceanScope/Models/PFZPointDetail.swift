import Foundation

struct PFZPointDetail: Codable, Identifiable, Hashable {
    let point: OceanGridPoint
    let demoScore: Double
    let factors: [ScoreFactor]
    let trendSeries: [TrendSeries]

    var id: UUID { point.id }
}
