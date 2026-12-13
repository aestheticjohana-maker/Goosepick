import SwiftUI

@main
struct GoosePickApp: App {
    @State private var model = AppModel()

    init() {
        Theme.Typography.registerFonts()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if model.account == nil {
                    WelcomeView()
                } else {
                    MainTabsView()
                }
            }
                .animation(Theme.Motion.spring, value: model.account == nil)
                .preferredColorScheme(model.appearance == .system ? nil : (model.appearance == .dark ? .dark : .light))
                .environment(model)
                .tint(Theme.Colors.deepBeak)
                .task { await model.load() }
        }
    }
}
