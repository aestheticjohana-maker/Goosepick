import SwiftUI

@main
struct GoosePickApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(model)
                .tint(Theme.Colors.deepBeak)
                .task { await model.load() }
        }
    }
}
