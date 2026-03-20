import Foundation

extension Date {
    static let defaultPFZVisualizationDate: Date = DateFormatter.oceanScopeAPI.date(from: "2023-07-15") ?? Date(timeIntervalSince1970: 1_689_379_200)
    static let defaultRouteDepartureTime: Date = {
        var calendar = Calendar(identifier: .gregorian)
        let timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.year, .month, .day, .hour], from: Date())
        return calendar.date(from: DateComponents(
            timeZone: timeZone,
            year: components.year,
            month: components.month,
            day: components.day,
            hour: components.hour,
            minute: 0,
            second: 0
        )) ?? Date()
    }()

    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    var apiDateString: String {
        DateFormatter.oceanScopeAPI.string(from: self)
    }

    var dashboardDateString: String {
        DateFormatter.oceanScopeDisplay.string(from: self)
    }

    var dashboardDateTimeString: String {
        DateFormatter.oceanScopeDateTimeDisplay.string(from: self)
    }
}

extension DateFormatter {
    static let oceanScopeAPI: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let oceanScopeDisplay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    static let oceanScopeDateTimeDisplay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

extension JSONDecoder {
    static var oceanScope: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let rawValue = try container.decode(String.self)

            if let date = DateFormatter.oceanScopeAPI.date(from: rawValue) {
                return date
            }

            if let date = ISO8601DateFormatter.oceanScopeFractional.date(from: rawValue)
                ?? ISO8601DateFormatter.oceanScope.date(from: rawValue)
            {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unsupported OceanScope date format: \(rawValue)"
            )
        }
        return decoder
    }
}

extension JSONEncoder {
    static var oceanScope: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(ISO8601DateFormatter.oceanScopeFractional.string(from: date))
        }
        return encoder
    }
}

extension ISO8601DateFormatter {
    static let oceanScopeFractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()

    static let oceanScope: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()
}
