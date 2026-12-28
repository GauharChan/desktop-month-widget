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
}
