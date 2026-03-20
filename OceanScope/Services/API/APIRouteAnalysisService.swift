import Foundation

final class APIRouteAnalysisService: RouteAnalysisProviding {
    let providerName = "OceanAgent Analyzer"
    let defaultRoute = RouteCoordinate.oceanAgentDemoRoute
    private(set) var isMock = false

    private let client: APIClient
    private let fallbackProvider: MockRouteAnalysisService

    init(client: APIClient) {
        self.client = client
        fallbackProvider = MockRouteAnalysisService()
    }

    func analyzeRoute(_ request: RouteAnalysisRequest) async throws -> RouteAnalysisResponse {
        do {
            let response: RouteAnalysisResponse = try await client.post("/api/analyze", body: request)
            isMock = false
            return response
        } catch {
            isMock = true
            return try await fallbackProvider.analyzeRoute(request)
        }
    }
}
