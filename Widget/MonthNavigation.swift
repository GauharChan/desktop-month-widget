import AppIntents
import Foundation

enum MonthNavigation {
    static let widgetKind = "com.gauhar.DesktopCalendar.month"

    private static let lock = NSLock()

    static func store(defaults: UserDefaults = .standard) -> MonthBrowseStore {
        MonthBrowseStore(defaults: defaults)
    }

    static func selectionStore(defaults: UserDefaults = .standard) -> DaySelectionStore {
        DaySelectionStore(defaults: defaults)
    }

    static func shift(
        by delta: Int,
        now: Date = Date(),
        calendar: Calendar = DesktopMonthCalendar.makeCalendar(),
        store: MonthBrowseStore = MonthNavigation.store(),
        selectionStore: DaySelectionStore = MonthNavigation.selectionStore()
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
        pruneSelection(
            today: today,
            browsed: next.month,
            calendar: calendar,
            selectionStore: selectionStore
        )
    }

    static func returnToCurrentMonth(
        store: MonthBrowseStore = MonthNavigation.store(),
        selectionStore: DaySelectionStore = MonthNavigation.selectionStore()
    ) {
        lock.lock()
        defer { lock.unlock() }
        store.save(nil)
        selectionStore.save(nil)
    }

    static func select(
        _ date: CivilDate,
        now: Date = Date(),
        calendar: Calendar = DesktopMonthCalendar.makeCalendar(),
        selectionStore: DaySelectionStore = MonthNavigation.selectionStore()
    ) {
        lock.lock()
        defer { lock.unlock() }

        let today = DesktopMonthCalendar.civilDate(from: now, calendar: calendar)
        selectionStore.save(DaySelectionSession(date: date, operatedOn: today))
    }

    static func displayedSelection(
        today: CivilDate,
        weeks: [MonthWeekRow],
        selectionStore: DaySelectionStore = MonthNavigation.selectionStore()
    ) -> CivilDate? {
        DaySelection.displayed(
            session: selectionStore.load(),
            today: today,
            weeks: weeks
        )
    }

    private static func pruneSelection(
        today: CivilDate,
        browsed: BrowsedMonth,
        calendar: Calendar,
        selectionStore: DaySelectionStore
    ) {
        let weeks = DesktopMonthCalendar.grid(browsed: browsed, today: today, calendar: calendar)
        if displayedSelection(today: today, weeks: weeks, selectionStore: selectionStore) == nil {
            selectionStore.save(nil)
        }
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

struct SelectDayIntent: AppIntent {
    static var title: LocalizedStringResource = "选中日期"
    static var isDiscoverable = false
    static var openAppWhenRun = false

    @available(macOS 26.0, *)
    static var supportedModes: IntentModes { .background }

    @Parameter(title: "年", default: 0)
    var year: Int

    @Parameter(title: "月", default: 0)
    var month: Int

    @Parameter(title: "日", default: 0)
    var day: Int

    init() {
        year = 0
        month = 0
        day = 0
    }

    init(date: CivilDate) {
        year = date.year
        month = date.month
        day = date.day
    }

    func perform() async throws -> some IntentResult {
        MonthNavigation.select(CivilDate(year: year, month: month, day: day))
        return .result()
    }
}
