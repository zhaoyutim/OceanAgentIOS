import Foundation

enum AppErrorState: Error, Identifiable, Equatable, LocalizedError {
    case networkFailure(String)
    case decodingFailure(String)
    case emptyData(String)
    case mockFallback(String)
    case unknown(String)

    var id: String {
        switch self {
        case let .networkFailure(message),
             let .decodingFailure(message),
             let .emptyData(message),
             let .mockFallback(message),
             let .unknown(message):
            return message
        }
    }

    var title: String {
        switch self {
        case .networkFailure:
            "Network Failure"
        case .decodingFailure:
            "Decoding Failure"
        case .emptyData:
            "No Data"
        case .mockFallback:
            "Mock Fallback"
        case .unknown:
            "Unexpected Error"
        }
    }

    var errorDescription: String? {
        switch self {
        case let .networkFailure(message),
             let .decodingFailure(message),
             let .emptyData(message),
             let .mockFallback(message),
             let .unknown(message):
            return message
        }
    }

    static func from(_ error: Error) -> AppErrorState {
        switch error {
        case let appError as AppErrorState:
            return appError
        case is DecodingError:
            return .decodingFailure("The response shape did not match the expected ocean data model.")
        case let networkError as NetworkingError:
            return .networkFailure(networkError.localizedDescription)
        default:
            return .unknown(error.localizedDescription)
        }
    }
}

enum ScreenState: Equatable {
    case idle
    case loading
    case ready
    case empty
    case failed(AppErrorState)
}
