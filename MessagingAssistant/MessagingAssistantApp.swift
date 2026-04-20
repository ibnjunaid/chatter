import SwiftUI

@main
struct MessagingAssistantApp: App {
    @StateObject private var permissionManager = PermissionManager()
    @StateObject private var windowScraper = WindowScraper()

    var body: some Scene {
        MenuBarExtra("Messaging Assistant", systemImage: "message.fill") {
            ContentView()
                .environmentObject(permissionManager)
                .environmentObject(windowScraper)
        }
        .menuBarExtraStyle(.window)
    }
}
