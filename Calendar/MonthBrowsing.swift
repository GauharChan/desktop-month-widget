import Foundation

struct BrowseSession: Equatable {
    var month: BrowsedMonth
    var operatedOn: CivilDate
}

enum MonthBrowsing {
    static func displayedMonth(session: BrowseSession?, today: CivilDate) -> BrowsedMonth {
        guard let session, session.operatedOn == today else {
            return DesktopMonthCalendar.currentMonth(on: today)
        }
        return session.month
    }

    static func applyingShift(
        session: BrowseSession?,
        today: CivilDate,
        delta: Int,
        calendar: Calendar
    ) -> BrowseSession {
        let base = displayedMonth(session: session, today: today)
        return BrowseSession(
            month: DesktopMonthCalendar.shift(base, by: delta, calendar: calendar),
            operatedOn: today
        )
    }
}

enum MonthTimeline {
    static func dates(startingAt now: Date, calendar: Calendar) -> [Date] {
        let startOfToday = calendar.startOfDay(for: now)
        guard let nextMidnight = calendar.date(byAdding: .day, value: 1, to: startOfToday) else {
            return [now]
        }
        return [now, nextMidnight]
    }
}
