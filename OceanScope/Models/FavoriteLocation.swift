import Foundation
import SwiftData

@Model
final class FavoriteLocation {
    var id: UUID
    var name: String
    var latitude: Double
    var longitude: Double
    var regionName: String
    var note: String?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        latitude: Double,
        longitude: Double,
        regionName: String,
        note: String? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.regionName = regionName
        self.note = note
        self.createdAt = createdAt
    }

    var coordinateLabel: String {
        String(format: "%.2f°, %.2f°", latitude, longitude)
    }
}
