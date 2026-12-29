import Foundation
import XCTest

final class MonthCalendarTests: XCTestCase {
    private let shanghai = TimeZone(identifier: "Asia/Shanghai")!
    private var calendar: Calendar {
        DesktopMonthCalendar.makeCalendar(timeZone: shanghai)
    }

    private let today = CivilDate(year: 2026, month: 12, day: 28)

    func testDecember2026GridMatchesScreenshot() {
        let weeks = DesktopMonthCalendar.grid(
            browsed: BrowsedMonth(year: 2026, month: 12),
            today: today,
            calendar: calendar
        )

        XCTAssertEqual(weeks.count, 6)
        XCTAssertEqual(weeks.map(\.weekNumber), [48, 49, 50, 51, 52, 1])
        XCTAssertEqual(weeks.first?.days.first?.date, CivilDate(year: 2026, month: 11, day: 29))
        XCTAssertEqual(weeks.last?.days.last?.date, CivilDate(year: 2027, month: 1, day: 9))

        let todayCells = weeks.flatMap(\.days).filter(\.isToday)
        XCTAssertEqual(todayCells.map(\.date), [CivilDate(year: 2026, month: 12, day: 28)])

        let decemberFirst = weeks[0].days[2]
        XCTAssertEqual(decemberFirst.date, CivilDate(year: 2026, month: 12, day: 1))
        XCTAssertTrue(decemberFirst.belongsToBrowsedMonth)
        XCTAssertFalse(decemberFirst.isWeekend)

        XCTAssertTrue(weeks[0].days[0].isWeekend)
        XCTAssertFalse(weeks[0].days[0].belongsToBrowsedMonth)
        XCTAssertTrue(weeks[4].days[6].belongsToBrowsedMonth == false)
        XCTAssertEqual(weeks[4].days[5].date, CivilDate(year: 2027, month: 1, day: 1))
    }

    func testLeapFebruaryKeepsSixRowsAndIncludesLeapDay() {
        let weeks = DesktopMonthCalendar.grid(
            browsed: BrowsedMonth(year: 2024, month: 2),
            today: CivilDate(year: 2024, month: 2, day: 29),
            calendar: calendar
        )

        XCTAssertEqual(weeks.count, 6)
        XCTAssertEqual(weeks.first?.days.first?.date, CivilDate(year: 2024, month: 1, day: 28))
        XCTAssertEqual(weeks.last?.days.last?.date, CivilDate(year: 2024, month: 3, day: 9))
        XCTAssertTrue(weeks.flatMap(\.days).contains { $0.date == CivilDate(year: 2024, month: 2, day: 29) && $0.isToday })
    }

    func testMonthShiftCrossesYearAndMonthEnds() {
        XCTAssertEqual(
            DesktopMonthCalendar.shift(BrowsedMonth(year: 2026, month: 1), by: 1, calendar: calendar),
            BrowsedMonth(year: 2026, month: 2)
        )
        XCTAssertEqual(
            DesktopMonthCalendar.shift(BrowsedMonth(year: 2026, month: 12), by: 1, calendar: calendar),
            BrowsedMonth(year: 2027, month: 1)
        )
        XCTAssertEqual(
            DesktopMonthCalendar.shift(BrowsedMonth(year: 2027, month: 1), by: -1, calendar: calendar),
            BrowsedMonth(year: 2026, month: 12)
        )
        XCTAssertEqual(
            DesktopMonthCalendar.shift(BrowsedMonth(year: 2026, month: 12), by: 2, calendar: calendar),
            BrowsedMonth(year: 2027, month: 2)
        )
    }

    func testBrowsedMonthStaysOnTheSameLocalDayAndResetsTheNextDay() {
        let session = BrowseSession(
            month: BrowsedMonth(year: 2027, month: 2),
            operatedOn: today
        )

        XCTAssertEqual(
            MonthBrowsing.displayedMonth(session: session, today: today),
            BrowsedMonth(year: 2027, month: 2)
        )
        XCTAssertEqual(
            MonthBrowsing.displayedMonth(session: session, today: CivilDate(year: 2026, month: 12, day: 29)),
            BrowsedMonth(year: 2026, month: 12)
        )
        XCTAssertEqual(
            MonthBrowsing.displayedMonth(session: nil, today: today),
            BrowsedMonth(year: 2026, month: 12)
        )
    }

    func testConsecutiveShiftsReadTheLatestBrowsedMonth() {
        let first = MonthBrowsing.applyingShift(
            session: nil,
            today: today,
            delta: 1,
            calendar: calendar
        )
        let second = MonthBrowsing.applyingShift(
            session: first,
            today: today,
            delta: 1,
            calendar: calendar
        )

        XCTAssertEqual(first.month, BrowsedMonth(year: 2027, month: 1))
        XCTAssertEqual(second.month, BrowsedMonth(year: 2027, month: 2))
        XCTAssertEqual(second.operatedOn, today)
    }

    func testShiftAfterNextDayStartsFromCurrentMonth() {
        let stale = BrowseSession(
            month: BrowsedMonth(year: 2027, month: 2),
            operatedOn: today
        )
        let nextDay = CivilDate(year: 2026, month: 12, day: 29)
        let shifted = MonthBrowsing.applyingShift(
            session: stale,
            today: nextDay,
            delta: 1,
            calendar: calendar
        )

        XCTAssertEqual(shifted.month, BrowsedMonth(year: 2027, month: 1))
        XCTAssertEqual(shifted.operatedOn, nextDay)
    }

    func testStoreSharesTheSameBrowsedMonth() {
        let suite = "DesktopCalendarTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let store = MonthBrowseStore(defaults: defaults)
        let session = BrowseSession(
            month: BrowsedMonth(year: 2027, month: 2),
            operatedOn: today
        )

        store.save(session)
        XCTAssertEqual(MonthBrowseStore(defaults: defaults).load(), session)

        store.save(nil)
        XCTAssertNil(store.load())
        defaults.removePersistentDomain(forName: suite)
    }

    func testTimelineOnlySchedulesNowAndNextLocalMidnight() {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = shanghai
        components.year = 2026
        components.month = 12
        components.day = 28
        components.hour = 15
        components.minute = 45
        let now = components.date!

        let dates = MonthTimeline.dates(startingAt: now, calendar: calendar)
        let nextMidnight = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: now)!)

        XCTAssertEqual(dates, [now, nextMidnight])
        XCTAssertEqual(
            calendar.dateComponents([.hour, .minute, .second], from: dates[1]),
            DateComponents(hour: 0, minute: 0, second: 0)
        )
    }

    func testDaysWithEventsOrDueRemindersAreMarked() {
        let grouped = DayAgenda.itemsByDay(
            events: [
                AgendaEvent(
                    title: "站会",
                    start: date(2026, 12, 28, 9, 0),
                    end: date(2026, 12, 28, 9, 30),
                    isAllDay: false
                )
            ],
            reminders: [
                AgendaReminder(
                    title: "交房租",
                    dueDate: DateComponents(year: 2026, month: 12, day: 30),
                    isCompleted: false
                )
            ],
            calendar: calendar
        )

        XCTAssertEqual(grouped[CivilDate(year: 2026, month: 12, day: 28)]?.map(\.title), ["站会"])
        XCTAssertEqual(grouped[CivilDate(year: 2026, month: 12, day: 30)]?.map(\.title), ["交房租"])
        XCTAssertNil(grouped[CivilDate(year: 2026, month: 12, day: 29)])
    }

    func testAllDayAndOvernightEventsCoverEachSpannedDay() {
        let grouped = DayAgenda.itemsByDay(
            events: [
                AgendaEvent(
                    title: "假期",
                    start: date(2026, 12, 24),
                    end: date(2026, 12, 26),
                    isAllDay: true
                ),
                AgendaEvent(
                    title: "跨夜值班",
                    start: date(2026, 12, 28, 22, 0),
                    end: date(2026, 12, 29, 2, 0),
                    isAllDay: false
                )
            ],
            reminders: [],
            calendar: calendar
        )

        XCTAssertEqual(grouped[CivilDate(year: 2026, month: 12, day: 24)]?.map(\.title), ["假期"])
        XCTAssertEqual(grouped[CivilDate(year: 2026, month: 12, day: 25)]?.map(\.title), ["假期"])
        XCTAssertNil(grouped[CivilDate(year: 2026, month: 12, day: 26)])
        XCTAssertEqual(grouped[CivilDate(year: 2026, month: 12, day: 28)]?.map(\.title), ["跨夜值班"])
        XCTAssertEqual(grouped[CivilDate(year: 2026, month: 12, day: 29)]?.map(\.title), ["跨夜值班"])
    }

    func testCompletedAndUndatedRemindersDoNotCreateDots() {
        let grouped = DayAgenda.itemsByDay(
            events: [],
            reminders: [
                AgendaReminder(
                    title: "已完成",
                    dueDate: DateComponents(year: 2026, month: 12, day: 28),
                    isCompleted: true
                ),
                AgendaReminder(
                    title: "无日期",
                    dueDate: nil,
                    isCompleted: false
                )
            ],
            calendar: calendar
        )

        XCTAssertTrue(grouped.isEmpty)
    }

    func testSelectionStoreRoundTrip() {
        let suite = "DesktopCalendarSelectionTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let store = DaySelectionStore(defaults: defaults)
        let session = DaySelectionSession(
            date: CivilDate(year: 2026, month: 12, day: 30),
            operatedOn: today
        )

        store.save(session)
        XCTAssertEqual(DaySelectionStore(defaults: defaults).load(), session)

        store.save(nil)
        XCTAssertNil(store.load())
        defaults.removePersistentDomain(forName: suite)
    }

    func testSelectionClearsWhenLeavingVisibleGridOrReturningHome() {
        let suite = "DesktopCalendarNavigationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let browseStore = MonthBrowseStore(defaults: defaults)
        let selectionStore = DaySelectionStore(defaults: defaults)
        let now = date(2026, 12, 28, 15, 45)

        MonthNavigation.select(
            CivilDate(year: 2026, month: 11, day: 29),
            now: now,
            calendar: calendar,
            selectionStore: selectionStore
        )
        MonthNavigation.shift(
            by: 1,
            now: now,
            calendar: calendar,
            store: browseStore,
            selectionStore: selectionStore
        )

        let januaryWeeks = DesktopMonthCalendar.grid(
            browsed: BrowsedMonth(year: 2027, month: 1),
            today: today,
            calendar: calendar
        )
        XCTAssertNil(
            MonthNavigation.displayedSelection(
                today: today,
                weeks: januaryWeeks,
                selectionStore: selectionStore
            )
        )

        MonthNavigation.select(
            CivilDate(year: 2026, month: 12, day: 30),
            now: now,
            calendar: calendar,
            selectionStore: selectionStore
        )
        MonthNavigation.returnToCurrentMonth(store: browseStore, selectionStore: selectionStore)
        XCTAssertNil(selectionStore.load())
        defaults.removePersistentDomain(forName: suite)
    }

    func testSelectionStaysWhenShiftedMonthStillShowsTheDay() {
        let suite = "DesktopCalendarKeepSelectionTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let browseStore = MonthBrowseStore(defaults: defaults)
        let selectionStore = DaySelectionStore(defaults: defaults)
        let now = date(2026, 12, 28, 15, 45)
        let selected = CivilDate(year: 2027, month: 1, day: 1)

        MonthNavigation.select(selected, now: now, calendar: calendar, selectionStore: selectionStore)
        MonthNavigation.shift(
            by: 1,
            now: now,
            calendar: calendar,
            store: browseStore,
            selectionStore: selectionStore
        )

        let januaryWeeks = DesktopMonthCalendar.grid(
            browsed: BrowsedMonth(year: 2027, month: 1),
            today: today,
            calendar: calendar
        )
        XCTAssertEqual(
            MonthNavigation.displayedSelection(
                today: today,
                weeks: januaryWeeks,
                selectionStore: selectionStore
            ),
            selected
        )
        defaults.removePersistentDomain(forName: suite)
    }

    func testSelectionClearsOnTheNextLocalDay() {
        let weeks = DesktopMonthCalendar.grid(
            browsed: BrowsedMonth(year: 2026, month: 12),
            today: today,
            calendar: calendar
        )
        let session = DaySelectionSession(
            date: CivilDate(year: 2026, month: 12, day: 30),
            operatedOn: today
        )

        XCTAssertEqual(
            DaySelection.displayed(session: session, today: today, weeks: weeks),
            CivilDate(year: 2026, month: 12, day: 30)
        )
        XCTAssertNil(
            DaySelection.displayed(
                session: session,
                today: CivilDate(year: 2026, month: 12, day: 29),
                weeks: weeks
            )
        )
    }

    func testAgendaSnapshotRoundTripKeepsEventsAndReminders() throws {
        let snapshot = AgendaSnapshot(
            generatedAt: date(2026, 12, 29, 10, 0),
            events: [
                AgendaEvent(
                    title: "元旦",
                    start: date(2027, 1, 1),
                    end: date(2027, 1, 2),
                    isAllDay: true
                )
            ],
            reminders: [
                AgendaReminder(
                    title: "交房租",
                    dueDate: DateComponents(year: 2026, month: 12, day: 30),
                    isCompleted: false
                )
            ]
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(AgendaSnapshot.self, from: data)
        XCTAssertEqual(decoded, snapshot)

        let grouped = DayAgenda.itemsByDay(
            events: decoded.events,
            reminders: decoded.reminders,
            calendar: calendar
        )
        XCTAssertEqual(grouped[CivilDate(year: 2027, month: 1, day: 1)]?.map(\.title), ["元旦"])
        XCTAssertEqual(grouped[CivilDate(year: 2026, month: 12, day: 30)]?.map(\.title), ["交房租"])
    }

    func testClearRemovesSavedAgendaSnapshot() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AgendaSnapshotClearTests.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let snapshot = AgendaSnapshot(
            generatedAt: date(2026, 12, 29, 10, 0),
            events: [
                AgendaEvent(
                    title: "站会",
                    start: date(2026, 12, 29, 9, 0),
                    end: date(2026, 12, 29, 9, 30),
                    isAllDay: false
                )
            ],
            reminders: []
        )

        try AgendaSnapshotStore.save(snapshot, directory: directory)
        XCTAssertEqual(AgendaSnapshotStore.load(directory: directory), snapshot)

        try AgendaSnapshotStore.clear(directory: directory)
        XCTAssertNil(AgendaSnapshotStore.load(directory: directory))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = shanghai
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        return components.date!
    }
}
