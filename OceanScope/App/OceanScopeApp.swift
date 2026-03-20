import SwiftData
import SwiftUI

@MainActor
@main
struct OceanScopeApp: App {
    @StateObject private var container = AppContainer.makeDefault()

    var body: some Scene {
        WindowGroup {
            RootTabView(container: container)
                .environmentObject(container)
                .environmentObject(container.preferences)
        }
        .modelContainer(container.persistence.modelContainer)
    }
}
