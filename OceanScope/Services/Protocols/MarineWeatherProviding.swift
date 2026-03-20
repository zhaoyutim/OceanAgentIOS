import Foundation

protocol MarineWeatherProviding {
    var providerName: String { get }
    var isMock: Bool { get }

    func fetchGrid(date: Date, layer: MarineLayerType) async throws -> MarineSnapshot
    func fetchPoint(latitude: Double, longitude: Double, date: Date) async throws -> MarinePointDetail
    func fetchCurrentStorms() async throws -> [StormSummary]
}
