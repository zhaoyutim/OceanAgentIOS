import Foundation

struct MarineSnapshot: Codable, Hashable {
    let date: Date
    let region: OceanRegion
    let headline: String
    let routeAdvisory: String
    let notes: [String]
    let points: [OceanGridPoint]

    var isEmpty: Bool {
        points.isEmpty
    }
}
