import Foundation

enum GeoMath {
    static func nauticalMiles(
        fromLatitude latitude1: Double,
        longitude longitude1: Double,
        toLatitude latitude2: Double,
        longitude longitude2: Double
    ) -> Double {
        let earthRadiusKilometers = 6_371.0
        let lat1 = latitude1 * .pi / 180
        let lon1 = longitude1 * .pi / 180
        let lat2 = latitude2 * .pi / 180
        let lon2 = longitude2 * .pi / 180

        let deltaLat = lat2 - lat1
        let deltaLon = lon2 - lon1
        let a = pow(sin(deltaLat / 2), 2) + cos(lat1) * cos(lat2) * pow(sin(deltaLon / 2), 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        let kilometers = earthRadiusKilometers * c
        return kilometers * 0.539957
    }
}
