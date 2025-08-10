
import SwiftUI

@main
struct FitChatHelperApp: App {
    // Inject the AppDelegate into the SwiftUI App lifecycle
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
