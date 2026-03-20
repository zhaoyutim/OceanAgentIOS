import Foundation

protocol RouteAnalysisProviding {
    var providerName: String { get }
    var isMock: Bool { get }
    var defaultRoute: [RouteCoordinate] { get }

    func analyzeRoute(_ request: RouteAnalysisRequest) async throws -> RouteAnalysisResponse
}
