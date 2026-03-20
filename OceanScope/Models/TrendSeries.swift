import Foundation

struct TrendPoint: Codable, Identifiable, Hashable {
    let id: UUID
    let timestamp: Date
    let value: Double

    init(id: UUID = UUID(), timestamp: Date, value: Double) {
        self.id = id
        self.timestamp = timestamp
        self.value = value
    }
}

struct TrendSeries: Codable, Identifiable, Hashable {
    let id: UUID
    let title: String
    let unitKind: LayerUnitKind
    let colorHex: String
    let precision: Int
    let points: [TrendPoint]

    init(
        id: UUID = UUID(),
        title: String,
        unitKind: LayerUnitKind,
        colorHex: String,
        precision: Int,
        points: [TrendPoint]
    ) {
        self.id = id
        self.title = title
        self.unitKind = unitKind
        self.colorHex = colorHex
        self.precision = precision
        self.points = points
    }
}
