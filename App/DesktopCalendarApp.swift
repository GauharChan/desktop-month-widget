import SwiftUI

@main
struct DesktopCalendarApp: App {
    var body: some Scene {
        WindowGroup("桌面月历") {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}
