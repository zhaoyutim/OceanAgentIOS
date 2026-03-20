import Foundation

struct RouteAnalysisRequest: Codable, Hashable {
    var lineCoords: [RouteCoordinate]
    var speedKnots: Double
    var samplePoints: Int
    var startTimeUTC: Date

    enum CodingKeys: String, CodingKey {
        case lineCoords = "line_coords"
        case speedKnots = "speed_knots"
        case samplePoints = "sample_points"
        case startTimeUTC = "start_time_utc"
    }
}
