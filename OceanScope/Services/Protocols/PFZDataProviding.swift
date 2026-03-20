import Foundation

protocol PFZDataProviding {
    var providerName: String { get }
    var isMock: Bool { get }

    func fetchGrid(date: Date, layer: PFZLayerType) async throws -> PFZSnapshot
    func fetchPoint(latitude: Double, longitude: Double, date: Date) async throws -> PFZPointDetail
}
