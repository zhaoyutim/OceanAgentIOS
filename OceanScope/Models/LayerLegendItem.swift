import Foundation

struct LayerLegendItem: Codable, Identifiable, Hashable {
    let id: UUID
    let label: String
    let value: Double
    let colorHex: String

    init(id: UUID = UUID(), label: String, value: Double, colorHex: String) {
        self.id = id
        self.label = label
        self.value = value
        self.colorHex = colorHex
    }
}
