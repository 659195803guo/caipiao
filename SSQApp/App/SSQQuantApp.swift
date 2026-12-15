import SwiftUI

@main
struct SSQQuantApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .preferredColorScheme(appState.config.themeMode.colorScheme)
        }
    }
}
