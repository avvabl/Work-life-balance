import SwiftUI

@main
struct WorkLifeBalanceApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @State private var serviceContainer = ServiceContainer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(serviceContainer)
        }
    }
}
