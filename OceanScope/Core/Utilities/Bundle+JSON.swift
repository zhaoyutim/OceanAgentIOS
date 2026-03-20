import Foundation

enum ResourceLoadingError: LocalizedError {
    case missing(String)

    var errorDescription: String? {
        switch self {
        case let .missing(resource):
            return "Missing bundled resource: \(resource)."
        }
    }
}

extension Bundle {
    func decode<T: Decodable>(
        _ type: T.Type,
        resource: String,
        withExtension ext: String = "json",
        subdirectory: String? = "Resources/MockData",
        decoder: JSONDecoder = .oceanScope
    ) throws -> T {
        if let url = url(forResource: resource, withExtension: ext, subdirectory: subdirectory) ??
            url(forResource: resource, withExtension: ext) {
            let data = try Data(contentsOf: url)
            return try decoder.decode(T.self, from: data)
        }

        if let resourceURL = resourceURL {
            let enumerator = FileManager.default.enumerator(at: resourceURL, includingPropertiesForKeys: nil)
            while let fileURL = enumerator?.nextObject() as? URL {
                if fileURL.lastPathComponent == "\(resource).\(ext)" {
                    let data = try Data(contentsOf: fileURL)
                    return try decoder.decode(T.self, from: data)
                }
            }
        }

        throw ResourceLoadingError.missing("\(resource).\(ext)")
    }
}
