import CoreLocation
import Foundation

struct OceanGridPoint: Codable, Identifiable, Hashable {
    let id: UUID
    let latitude: Double
    let longitude: Double
    let label: String?
    let values: [String: Double]

    init(
        id: UUID = UUID(),
        latitude: Double,
        longitude: Double,
        label: String? = nil,
        values: [String: Double]
    ) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
        self.label = label
        self.values = values
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var coordinateLabel: String {
        String(format: "%.2f°, %.2f°", latitude, longitude)
    }

    func value(for layer: PFZLayerType) -> Double? {
        values[layer.rawValue]
    }

    func value(for layer: MarineLayerType) -> Double? {
        values[layer.rawValue]
    }

    func withValue(_ value: Double, for key: String) -> OceanGridPoint {
        var updated = values
        updated[key] = value
        return OceanGridPoint(
            id: id,
            latitude: latitude,
            longitude: longitude,
            label: label,
            values: updated
        )
    }

    func distanceSquared(to latitude: Double, longitude: Double) -> Double {
        let lat = self.latitude - latitude
        let lon = self.longitude - longitude
        return (lat * lat) + (lon * lon)
    }
}
