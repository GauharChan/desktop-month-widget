import Foundation

struct CivilDate: Equatable, Hashable {
    var year: Int
    var month: Int
    var day: Int
}

struct BrowsedMonth: Equatable, Hashable {
    var year: Int
    var month: Int
}

struct MonthDayCell: Equatable {
    var date: CivilDate
    var belongsToBrowsedMonth: Bool
    var isToday: Bool
    var isWeekend: Bool
}

struct MonthWeekRow: Equatable {
    var weekNumber: Int
    var days: [MonthDayCell]
}

enum DesktopMonthCalendar {
    static func makeCalendar(timeZone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "zh_CN")
        calendar.timeZone = timeZone
        calendar.firstWeekday = 1
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }

    static func currentMonth(on today: CivilDate) -> BrowsedMonth {
        BrowsedMonth(year: today.year, month: today.month)
    }

    static func civilDate(from date: Date, calendar: Calendar) -> CivilDate {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return CivilDate(year: parts.year ?? 1, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    static func startOfDay(on civil: CivilDate, calendar: Calendar) -> Date? {
        var parts = DateComponents()
        parts.calendar = calendar
        parts.timeZone = calendar.timeZone
        parts.year = civil.year
        parts.month = civil.month
        parts.day = civil.day
        guard let date = calendar.date(from: parts) else {
            return nil
        }
        return calendar.startOfDay(for: date)
    }

    static func shift(_ month: BrowsedMonth, by delta: Int, calendar: Calendar) -> BrowsedMonth {
        guard
            let start = noon(on: CivilDate(year: month.year, month: month.month, day: 1), calendar: calendar),
            let shifted = calendar.date(byAdding: .month, value: delta, to: start)
        else {
            return month
        }
        let parts = calendar.dateComponents([.year, .month], from: shifted)
        return BrowsedMonth(year: parts.year ?? month.year, month: parts.month ?? month.month)
    }

    static func grid(
        browsed: BrowsedMonth,
        today: CivilDate,
        calendar: Calendar
    ) -> [MonthWeekRow] {
        guard
            let firstOfMonth = noon(on: CivilDate(year: browsed.year, month: browsed.month, day: 1), calendar: calendar)
        else {
            return []
        }

        let weekday = calendar.component(.weekday, from: firstOfMonth)
        let leadingDays = (weekday - calendar.firstWeekday + 7) % 7
        guard let gridStart = calendar.date(byAdding: .day, value: -leadingDays, to: calendar.startOfDay(for: firstOfMonth)) else {
            return []
        }

        return (0..<6).map { row in
            let sunday = calendar.date(byAdding: .day, value: row * 7, to: gridStart) ?? gridStart
            let days = (0..<7).map { column -> MonthDayCell in
                let date = calendar.date(byAdding: .day, value: column, to: sunday) ?? sunday
                let civil = civilDate(from: date, calendar: calendar)
                let dayWeekday = calendar.component(.weekday, from: date)
                return MonthDayCell(
                    date: civil,
                    belongsToBrowsedMonth: civil.year == browsed.year && civil.month == browsed.month,
                    isToday: civil == today,
                    isWeekend: dayWeekday == 1 || dayWeekday == 7
                )
            }
            return MonthWeekRow(
                weekNumber: calendar.component(.weekOfYear, from: sunday),
                days: days
            )
        }
    }

    private static func noon(on civil: CivilDate, calendar: Calendar) -> Date? {
        var parts = DateComponents()
        parts.calendar = calendar
        parts.timeZone = calendar.timeZone
        parts.year = civil.year
        parts.month = civil.month
        parts.day = civil.day
        parts.hour = 12
        return calendar.date(from: parts)
    }
}
