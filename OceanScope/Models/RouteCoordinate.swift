import CoreLocation
import Foundation

struct RouteCoordinate: Codable, Identifiable, Hashable {
    let id: UUID
    var longitude: Double
    var latitude: Double

    init(id: UUID = UUID(), longitude: Double, latitude: Double) {
        self.id = id
        self.longitude = longitude
        self.latitude = latitude
    }

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        longitude = try container.decode(Double.self)
        latitude = try container.decode(Double.self)
        id = UUID()
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(longitude)
        try container.encode(latitude)
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var displayLabel: String {
        String(format: "%.2f°, %.2f°", latitude, longitude)
    }

    static let oceanAgentDemoRoute: [RouteCoordinate] = [
        RouteCoordinate(longitude: 121.0, latitude: 2.0),
        RouteCoordinate(longitude: 132.0, latitude: 8.0),
        RouteCoordinate(longitude: 145.0, latitude: 14.0),
        RouteCoordinate(longitude: 160.0, latitude: 19.0)
    ]
}
