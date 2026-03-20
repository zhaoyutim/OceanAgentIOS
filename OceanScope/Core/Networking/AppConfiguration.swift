import Foundation

enum ServiceBackend: String, CaseIterable, Codable {
    case mock
    case api
}

struct APIConfiguration: Codable, Hashable {
    let baseURL: URL
    let timeoutInterval: TimeInterval
}

struct AppConfiguration: Codable, Hashable {
    let serviceBackend: ServiceBackend
    let api: APIConfiguration

    static let `default` = AppConfiguration(
        serviceBackend: .api,
        api: APIConfiguration(
            baseURL: URL(string: "http://127.0.0.1:8000")!,
            timeoutInterval: 20
        )
    )
}
