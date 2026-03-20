import SwiftData

@MainActor
final class PersistenceController {
    let modelContainer: ModelContainer

    init(inMemory: Bool = false) {
        let schema = Schema([
            FavoriteLocation.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)

        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create SwiftData container: \(error)")
        }
    }
}
