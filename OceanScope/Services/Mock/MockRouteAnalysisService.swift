import Foundation

final class MockRouteAnalysisService: RouteAnalysisProviding {
    let providerName = "Bundled Route Analyzer Mock"
    let isMock = true
    let defaultRoute = RouteCoordinate.oceanAgentDemoRoute

    func analyzeRoute(_ request: RouteAnalysisRequest) async throws -> RouteAnalysisResponse {
        try await Task.sleep(nanoseconds: 500_000_000)

        let line = request.lineCoords.count >= 2 ? request.lineCoords : defaultRoute
        let optimized = optimizedRoute(from: line)
        let samples = buildSamples(for: line, sampleCount: request.samplePoints, startTimeUTC: request.startTimeUTC)
        let hotspots = buildHotspots(from: samples)
        let routeMeta = routeMeta(for: line, speedKnots: request.speedKnots, departureTimeUTC: request.startTimeUTC)
        let optimizedMeta = optimizedMeta(for: optimized, speedKnots: request.speedKnots)

        return RouteAnalysisResponse(
            routeMeta: routeMeta,
            optimizedRouteMeta: optimizedMeta,
            analysis: buildMockReport(routeMeta: routeMeta, optimizedMeta: optimizedMeta, hotspots: hotspots, samples: samples),
            samples: samples,
            riskHotspots: hotspots,
            optimizedRouteCoords: optimized,
            envPlotJPEGBase64: ""
        )
    }

    private func optimizedRoute(from route: [RouteCoordinate]) -> [RouteCoordinate] {
        guard route.count > 2 else { return route }

        return route.enumerated().map { index, waypoint in
            guard index != 0, index != route.count - 1 else { return waypoint }
            let longitudeOffset = index.isMultiple(of: 2) ? -0.55 : 0.38
            let latitudeOffset = index.isMultiple(of: 2) ? 0.48 : -0.34
            return RouteCoordinate(
                longitude: waypoint.longitude + longitudeOffset,
                latitude: waypoint.latitude + latitudeOffset
            )
        }
    }

    private func buildSamples(for route: [RouteCoordinate], sampleCount: Int, startTimeUTC: Date) -> [RouteAnalysisSample] {
        let coordinates = interpolatedCoordinates(route, count: max(sampleCount, 8))
        let stepHours = max(routeLengthKM(for: route) / 42.0 / Double(max(coordinates.count - 1, 1)), 0.2)

        return coordinates.enumerated().map { index, coordinate in
            let progress = Double(index) / Double(max(coordinates.count - 1, 1))
            let wind = 8.5 + 6.8 * sin(progress * .pi) + 1.2 * cos(progress * 5.4)
            let wave = 1.1 + 2.3 * pow(sin(progress * .pi * 1.15), 2)
            let current = 0.34 + 0.76 * abs(sin(progress * .pi * 2.2))
            let sst = 26.4 + 1.7 * sin(progress * .pi * 0.8 + 0.25)
            let riskScore = min(
                max(
                    (wind / 18.0) * 0.42 +
                    (wave / 4.0) * 0.34 +
                    (current / 1.2) * 0.16 +
                    (progress > 0.55 && progress < 0.82 ? 0.1 : 0.03),
                    0.08
                ),
                0.96
            )

            return RouteAnalysisSample(
                timestamp: startTimeUTC.addingTimeInterval(Double(index) * stepHours * 3_600),
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                windSpeedMPS: wind,
                waveHeightM: wave,
                currentSpeedMPS: current,
                sstC: sst,
                riskScore: riskScore,
                riskLevelText: riskLevel(for: riskScore).rawValue,
                riskReasons: reasons(wind: wind, wave: wave, current: current, riskScore: riskScore)
            )
        }
    }

    private func buildHotspots(from samples: [RouteAnalysisSample]) -> [RouteRiskHotspot] {
        let elevated = samples
            .filter { $0.riskScore >= 0.7 }
            .sorted { $0.riskScore > $1.riskScore }

        if elevated.isEmpty {
            guard let fallback = samples.max(by: { $0.riskScore < $1.riskScore }) else { return [] }
            return [
                RouteRiskHotspot(
                    latitude: fallback.latitude,
                    longitude: fallback.longitude,
                    radiusKM: 95,
                    riskScore: fallback.riskScore,
                    severityText: riskLevel(for: fallback.riskScore).rawValue,
                    reasons: fallback.riskReasons,
                    timeStartUTC: fallback.timestamp,
                    timeEndUTC: fallback.timestamp.addingTimeInterval(7_200)
                )
            ]
        }

        return Array(elevated.prefix(2)).enumerated().map { index, sample in
            RouteRiskHotspot(
                latitude: sample.latitude,
                longitude: sample.longitude,
                radiusKM: index == 0 ? 120 : 88,
                riskScore: sample.riskScore,
                severityText: riskLevel(for: sample.riskScore).rawValue,
                reasons: sample.riskReasons,
                timeStartUTC: sample.timestamp,
                timeEndUTC: sample.timestamp.addingTimeInterval(index == 0 ? 10_800 : 7_200)
            )
        }
    }

    private func routeMeta(for route: [RouteCoordinate], speedKnots: Double, departureTimeUTC: Date) -> RoutePlanMeta {
        let lengthKM = routeLengthKM(for: route)
        let speedKMH = max(speedKnots * 1.852, 0.1)
        return RoutePlanMeta(
            lengthKM: round(lengthKM * 100) / 100,
            speedKnots: round(speedKnots * 10) / 10,
            totalHours: round(lengthKM / speedKMH * 100) / 100,
            departureTimeUTC: departureTimeUTC
        )
    }

    private func optimizedMeta(for route: [RouteCoordinate], speedKnots: Double) -> OptimizedRoutePlanMeta {
        let lengthKM = routeLengthKM(for: route)
        let speedKMH = max(speedKnots * 1.852, 0.1)
        return OptimizedRoutePlanMeta(
            status: "mock_optimized",
            lengthKM: round(lengthKM * 100) / 100,
            totalHours: round(lengthKM / speedKMH * 100) / 100,
            waypointCount: route.count
        )
    }

    private func buildMockReport(
        routeMeta: RoutePlanMeta,
        optimizedMeta: OptimizedRoutePlanMeta,
        hotspots: [RouteRiskHotspot],
        samples: [RouteAnalysisSample]
    ) -> String {
        let peakRisk = Int(((samples.map(\.riskScore).max() ?? 0) * 100).rounded())
        let hotspotSummary = hotspots.map { hotspot in
            "- \(hotspot.riskLevel.title) corridor near \(String(format: "%.2f", hotspot.latitude))°, \(String(format: "%.2f", hotspot.longitude))°."
        }.joined(separator: "\n")

        return """
        ## Mock Route Intelligence

        The preview analyzer replicated the OceanAgent route workflow and generated a demo VLM briefing for this route. The optimized track keeps the same endpoints while trimming exposure through the central hazard corridor.

        ### Route Outcome
        - Original route length: \(String(format: "%.1f", routeMeta.lengthKM)) km
        - Optimized route length: \(String(format: "%.1f", optimizedMeta.lengthKM)) km
        - Peak along-track risk: \(peakRisk)/100

        ### Watch Items
        \(hotspotSummary.isEmpty ? "- No elevated hotspots were synthesized for this preview run." : hotspotSummary)

        ### Operations Note
        Use the live API mode to run the real OceanAgent optimizer, environmental sampling, and VLM reasoning chain against the backend.
        """
    }

    private func interpolatedCoordinates(_ route: [RouteCoordinate], count: Int) -> [RouteCoordinate] {
        guard route.count >= 2 else { return route }

        let distances = cumulativeDistances(for: route)
        let totalDistance = distances.last ?? 0
        guard totalDistance > 0 else { return Array(repeating: route[0], count: count) }

        return (0 ..< count).map { index in
            let target = totalDistance * Double(index) / Double(max(count - 1, 1))
            let segmentIndex = max(1, distances.firstIndex(where: { $0 >= target }) ?? (route.count - 1))
            let start = route[segmentIndex - 1]
            let end = route[segmentIndex]
            let segmentStart = distances[segmentIndex - 1]
            let segmentEnd = distances[segmentIndex]
            let ratio = segmentEnd == segmentStart ? 0 : (target - segmentStart) / (segmentEnd - segmentStart)
            return RouteCoordinate(
                longitude: start.longitude + (end.longitude - start.longitude) * ratio,
                latitude: start.latitude + (end.latitude - start.latitude) * ratio
            )
        }
    }

    private func cumulativeDistances(for route: [RouteCoordinate]) -> [Double] {
        var result: [Double] = [0]
        for index in 1 ..< route.count {
            let previous = route[index - 1]
            let current = route[index]
            let distanceNM = GeoMath.nauticalMiles(
                fromLatitude: previous.latitude,
                longitude: previous.longitude,
                toLatitude: current.latitude,
                longitude: current.longitude
            )
            result.append((result.last ?? 0) + distanceNM * 1.852)
        }
        return result
    }

    private func routeLengthKM(for route: [RouteCoordinate]) -> Double {
        cumulativeDistances(for: route).last ?? 0
    }

    private func reasons(wind: Double, wave: Double, current: Double, riskScore: Double) -> [String] {
        var reasons: [String] = []
        if wind >= 14 { reasons.append("Fresh-to-strong wind band crosses the planned leg.") }
        if wave >= 2.8 { reasons.append("Wave height is likely to amplify vessel motion.") }
        if current >= 0.9 { reasons.append("Current shear may degrade heading control and ETA stability.") }
        if reasons.isEmpty {
            reasons.append(riskScore >= 0.6 ? "Stacked moderate factors justify closer watchkeeping." : "Background ocean state remains manageable.")
        }
        return reasons
    }

    private func riskLevel(for riskScore: Double) -> RiskLevel {
        switch riskScore {
        case ..<0.35:
            .low
        case ..<0.62:
            .moderate
        case ..<0.82:
            .high
        default:
            .severe
        }
    }
}
