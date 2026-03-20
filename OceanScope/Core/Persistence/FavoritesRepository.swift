import Foundation
import SwiftData

@MainActor
final class FavoritesRepository {
    private let context: ModelContext

    init(modelContainer: ModelContainer) {
        context = ModelContext(modelContainer)
        context.autosaveEnabled = false
    }

    func fetchFavorites() throws -> [FavoriteLocation] {
        let descriptor = FetchDescriptor<FavoriteLocation>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func favoriteCount() throws -> Int {
        try fetchFavorites().count
    }

    func isFavorite(latitude: Double, longitude: Double) throws -> Bool {
        try fetchFavorites().contains {
            abs($0.latitude - latitude) < 0.01 && abs($0.longitude - longitude) < 0.01
        }
    }

    @discardableResult
    func toggleFavorite(
        name: String,
        latitude: Double,
        longitude: Double,
        regionName: String,
        note: String? = nil
    ) throws -> Bool {
        if let existing = try findFavorite(latitude: latitude, longitude: longitude) {
            context.delete(existing)
            try context.save()
            return false
        }

        let favorite = FavoriteLocation(
            name: name,
            latitude: latitude,
            longitude: longitude,
            regionName: regionName,
            note: note
        )
        context.insert(favorite)
        try context.save()
        return true
    }

    func delete(_ favorite: FavoriteLocation) throws {
        context.delete(favorite)
        try context.save()
    }

    func delete(at offsets: IndexSet, from favorites: [FavoriteLocation]) throws {
        for index in offsets {
            context.delete(favorites[index])
        }
        try context.save()
    }

    private func findFavorite(latitude: Double, longitude: Double) throws -> FavoriteLocation? {
        try fetchFavorites().first {
            abs($0.latitude - latitude) < 0.01 && abs($0.longitude - longitude) < 0.01
        }
    }
}
