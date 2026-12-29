import SwiftUI

@main
struct DesktopCalendarApp: App {
    @StateObject private var access = CalendarAccess()

    var body: some Scene {
        WindowGroup("桌面月历") {
            ContentView(access: access)
        }
        .windowResizability(.contentSize)
    }
}
