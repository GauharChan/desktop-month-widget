import AppIntents
import Foundation

enum MonthNavigation {
    static let widgetKind = "com.gauhar.DesktopCalendar.month"

    private static let lock = NSLock()

    static func store(defaults: UserDefaults = .standard) -> MonthBrowseStore {
        MonthBrowseStore(defaults: defaults)
    }

    static func shift(
        by delta: Int,
        now: Date = Date(),
        calendar: Calendar = DesktopMonthCalendar.makeCalendar(),
        store: MonthBrowseStore = MonthNavigation.store()
    ) {
        lock.lock()
        defer { lock.unlock() }

        let today = DesktopMonthCalendar.civilDate(from: now, calendar: calendar)
        let next = MonthBrowsing.applyingShift(
            session: store.load(),
            today: today,
            delta: delta,
            calendar: calendar
        )
        store.save(next)
    }

    static func returnToCurrentMonth(
        store: MonthBrowseStore = MonthNavigation.store()
    ) {
        lock.lock()
        defer { lock.unlock() }
        store.save(nil)
    }
}

struct ShiftMonthIntent: AppIntent {
    static var title: LocalizedStringResource = "翻月"
    static var isDiscoverable = false
    static var openAppWhenRun = false

    @available(macOS 26.0, *)
    static var supportedModes: IntentModes { .background }

    @Parameter(title: "月数", default: 0)
    var delta: Int

    init() {
        delta = 0
    }

    init(delta: Int) {
        self.delta = delta
    }

    func perform() async throws -> some IntentResult {
        MonthNavigation.shift(by: delta)
        return .result()
    }
}

struct ReturnToCurrentMonthIntent: AppIntent {
    static var title: LocalizedStringResource = "回到本月"
    static var isDiscoverable = false
    static var openAppWhenRun = false

    @available(macOS 26.0, *)
    static var supportedModes: IntentModes { .background }

    func perform() async throws -> some IntentResult {
        MonthNavigation.returnToCurrentMonth()
        return .result()
    }
}
