import SwiftUI

struct ContentView: View {
    @EnvironmentObject var permissionManager: PermissionManager
    @EnvironmentObject var windowScraper: WindowScraper

    var body: some View {
        VStack(spacing: 16) {
            Text("Messaging Assistant")
                .font(.headline)

            if !permissionManager.hasAccessibilityPermission || !permissionManager.hasScreenRecordingPermission {
                VStack {
                    Text("Permissions Required")
                        .foregroundColor(.red)
                    Button("Request Permissions") {
                        permissionManager.requestPermissions()
                    }
                }
            } else {
                VStack {
                    Text("Ready to scrape")
                        .foregroundColor(.green)
                    Button(windowScraper.isScraping ? "Stop Scraping" : "Start Scraping") {
                        if windowScraper.isScraping {
                            windowScraper.stopScraping()
                        } else {
                            windowScraper.startScraping()
                        }
                    }
                }
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding()
        .frame(width: 300, height: 200)
    }
}
