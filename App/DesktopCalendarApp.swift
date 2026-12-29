import SwiftUI

@main
struct DesktopCalendarApp: App {
    @StateObject private var access = CalendarAccess()

    var body: some Scene {
        WindowGroup("日历小组件") {
            ContentView(access: access)
        }
        .windowResizability(.contentSize)
    }
}
