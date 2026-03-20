import SwiftData
import SwiftUI

@MainActor
struct PreviewScaffold<Content: View>: View {
    @StateObject private var container = AppContainer.makePreview()
    private let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        content()
            .environmentObject(container)
            .environmentObject(container.preferences)
            .modelContainer(container.persistence.modelContainer)
    }
}

extension UserDefaults {
    static let previewSuite = UserDefaults(suiteName: "OceanScopePreview")!
}
