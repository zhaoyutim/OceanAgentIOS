import CoreLocation
import Foundation

struct RoutePlanMeta: Codable, Hashable {
    let lengthKM: Double
    let speedKnots: Double
    let totalHours: Double
    let departureTimeUTC: Date

    enum CodingKeys: String, CodingKey {
        case lengthKM = "length_km"
        case speedKnots = "speed_knots"
        case totalHours = "total_hours"
        case departureTimeUTC = "departure_time_utc"
    }
}

struct OptimizedRoutePlanMeta: Codable, Hashable {
    let status: String
    let lengthKM: Double
    let totalHours: Double
    let waypointCount: Int

    enum CodingKeys: String, CodingKey {
        case status
        case lengthKM = "length_km"
        case totalHours = "total_hours"
        case waypointCount = "waypoint_count"
    }
}

struct RouteAnalysisSample: Codable, Identifiable, Hashable {
    let id: UUID
    let timestamp: Date
    let latitude: Double
    let longitude: Double
    let windSpeedMPS: Double
    let waveHeightM: Double
    let currentSpeedMPS: Double
    let sstC: Double
    let riskScore: Double
    let riskLevelText: String
    let riskReasons: [String]

    enum CodingKeys: String, CodingKey {
        case timestamp
        case latitude = "lat"
        case longitude = "lon"
        case windSpeedMPS = "wind_speed_mps"
        case waveHeightM = "wave_height_m"
        case currentSpeedMPS = "current_speed_mps"
        case sstC = "sst_c"
        case riskScore = "risk_score"
        case riskLevelText = "risk_level"
        case riskReasons = "risk_reasons"
    }

    init(
        id: UUID = UUID(),
        timestamp: Date,
        latitude: Double,
        longitude: Double,
        windSpeedMPS: Double,
        waveHeightM: Double,
        currentSpeedMPS: Double,
        sstC: Double,
        riskScore: Double,
        riskLevelText: String,
        riskReasons: [String]
    ) {
        self.id = id
        self.timestamp = timestamp
        self.latitude = latitude
        self.longitude = longitude
        self.windSpeedMPS = windSpeedMPS
        self.waveHeightM = waveHeightM
        self.currentSpeedMPS = currentSpeedMPS
        self.sstC = sstC
        self.riskScore = riskScore
        self.riskLevelText = riskLevelText
        self.riskReasons = riskReasons
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        timestamp = try container.decode(Date.self, forKey: .timestamp)
        latitude = try container.decode(Double.self, forKey: .latitude)
        longitude = try container.decode(Double.self, forKey: .longitude)
        windSpeedMPS = try container.decode(Double.self, forKey: .windSpeedMPS)
        waveHeightM = try container.decode(Double.self, forKey: .waveHeightM)
        currentSpeedMPS = try container.decode(Double.self, forKey: .currentSpeedMPS)
        sstC = try container.decode(Double.self, forKey: .sstC)
        riskScore = try container.decode(Double.self, forKey: .riskScore)
        riskLevelText = try container.decode(String.self, forKey: .riskLevelText)
        riskReasons = try container.decode([String].self, forKey: .riskReasons)
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var riskLevel: RiskLevel {
        RiskLevel(rawValue: riskLevelText.lowercased()) ?? .moderate
    }
}

struct RouteRiskHotspot: Codable, Identifiable, Hashable {
    let id: UUID
    let latitude: Double
    let longitude: Double
    let radiusKM: Double
    let riskScore: Double
    let severityText: String
    let reasons: [String]
    let timeStartUTC: Date
    let timeEndUTC: Date

    enum CodingKeys: String, CodingKey {
        case latitude = "lat"
        case longitude = "lon"
        case radiusKM = "radius_km"
        case riskScore = "risk_score"
        case severityText = "severity"
        case reasons
        case timeStartUTC = "time_start_utc"
        case timeEndUTC = "time_end_utc"
    }

    init(
        id: UUID = UUID(),
        latitude: Double,
        longitude: Double,
        radiusKM: Double,
        riskScore: Double,
        severityText: String,
        reasons: [String],
        timeStartUTC: Date,
        timeEndUTC: Date
    ) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
        self.radiusKM = radiusKM
        self.riskScore = riskScore
        self.severityText = severityText
        self.reasons = reasons
        self.timeStartUTC = timeStartUTC
        self.timeEndUTC = timeEndUTC
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        latitude = try container.decode(Double.self, forKey: .latitude)
        longitude = try container.decode(Double.self, forKey: .longitude)
        radiusKM = try container.decode(Double.self, forKey: .radiusKM)
        riskScore = try container.decode(Double.self, forKey: .riskScore)
        severityText = try container.decode(String.self, forKey: .severityText)
        reasons = try container.decode([String].self, forKey: .reasons)
        timeStartUTC = try container.decode(Date.self, forKey: .timeStartUTC)
        timeEndUTC = try container.decode(Date.self, forKey: .timeEndUTC)
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var riskLevel: RiskLevel {
        RiskLevel(rawValue: severityText.lowercased()) ?? .moderate
    }
}

struct RouteAnalysisResponse: Codable, Hashable {
    let routeMeta: RoutePlanMeta
    let optimizedRouteMeta: OptimizedRoutePlanMeta
    let analysis: String
    let samples: [RouteAnalysisSample]
    let riskHotspots: [RouteRiskHotspot]
    let optimizedRouteCoords: [RouteCoordinate]
    let envPlotJPEGBase64: String

    enum CodingKeys: String, CodingKey {
        case routeMeta = "route_meta"
        case optimizedRouteMeta = "optimized_route_meta"
        case analysis
        case samples
        case riskHotspots = "risk_hotspots"
        case optimizedRouteCoords = "optimized_route_coords"
        case envPlotJPEGBase64 = "env_plot_jpeg_base64"
    }

    var environmentPlotData: Data? {
        guard !envPlotJPEGBase64.isEmpty else { return nil }
        return Data(base64Encoded: envPlotJPEGBase64, options: .ignoreUnknownCharacters)
    }
}
