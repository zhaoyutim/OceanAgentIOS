import Foundation
import Testing
@testable import OceanScope

struct OceanScopeTests {
    @Test func pfzScoreRewardsBalancedHabitatInputs() {
        let point = OceanGridPoint(
            latitude: 12,
            longitude: 132,
            label: "Test Point",
            values: [
                PFZLayerType.sst.rawValue: 27.5,
                PFZLayerType.chlorophyll.rawValue: 0.34,
                PFZLayerType.seaLevelAnomaly.rawValue: 14,
                PFZLayerType.surfaceCurrent.rawValue: 0.72,
                PFZLayerType.oxygen.rawValue: 5.9
            ]
        )

        let result = PFZScoringEngine.evaluate(point: point)
        #expect(result.score > 60)
    }

    @Test func navigationRiskEscalatesWithStormAndWarning() {
        let risk = NavigationRiskEngine.evaluate(
            windSpeed: 18,
            gust: 24,
            waveHeight: 3.8,
            precipitation: 14,
            stormNearby: true,
            highestAlert: .warning
        )

        #expect(risk.score > 70)
        #expect(risk.level == .high || risk.level == .severe)
    }

    @Test func oceanScopeDecoderHandlesDateOnlyAndISO8601DateTimes() throws {
        struct Payload: Decodable {
            let date: Date
            let timestamp: Date
        }

        let json = """
        {
          "date": "2023-07-15",
          "timestamp": "2026-03-20T14:00:00+00:00"
        }
        """.data(using: .utf8)!

        let payload = try JSONDecoder.oceanScope.decode(Payload.self, from: json)

        #expect(payload.date.apiDateString == "2023-07-15")
        #expect(ISO8601DateFormatter.oceanScope.string(from: payload.timestamp) == "2026-03-20T14:00:00Z")
    }
}
