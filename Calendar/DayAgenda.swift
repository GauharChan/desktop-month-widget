import Foundation

enum AgendaItemKind: Equatable {
    case allDayEvent
    case timedEvent
    case reminder
}

struct AgendaEvent: Equatable, Codable {
    var title: String
    var start: Date
    var end: Date
    var isAllDay: Bool
}

struct AgendaReminder: Equatable, Codable {
    var title: String
    var dueDate: DateComponents?
    var isCompleted: Bool
}

struct AgendaItem: Equatable {
    var title: String
    var timeText: String
    var kind: AgendaItemKind
    var sortDate: Date
}

enum DayAgenda {
    static func itemsByDay(
        events: [AgendaEvent],
        reminders: [AgendaReminder],
        calendar: Calendar
    ) -> [CivilDate: [AgendaItem]] {
        var grouped: [CivilDate: [AgendaItem]] = [:]

        events.forEach { event in
            coveredDays(start: event.start, end: event.end, calendar: calendar).forEach { day in
                grouped[day, default: []].append(item(for: event, calendar: calendar))
            }
        }

        reminders.forEach { reminder in
            guard let item = item(for: reminder, calendar: calendar),
                  let day = dueDay(for: reminder, calendar: calendar)
            else {
                return
            }
            grouped[day, default: []].append(item)
        }

        return grouped.mapValues(sorted)
    }

    static func coveredDays(start: Date, end: Date, calendar: Calendar) -> [CivilDate] {
        let startDay = calendar.startOfDay(for: start)
        let lastInstant: Date
        if end > start, calendar.startOfDay(for: end) == end {
            lastInstant = end.addingTimeInterval(-1)
        } else {
            lastInstant = max(start, end)
        }
        let endDay = calendar.startOfDay(for: lastInstant)

        var days: [CivilDate] = []
        var cursor = startDay
        while cursor <= endDay {
            days.append(DesktopMonthCalendar.civilDate(from: cursor, calendar: calendar))
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else {
                break
            }
            cursor = next
        }
        return days
    }

    static func gridInterval(for weeks: [MonthWeekRow], calendar: Calendar) -> DateInterval? {
        guard
            let first = weeks.first?.days.first?.date,
            let last = weeks.last?.days.last?.date,
            let start = DesktopMonthCalendar.startOfDay(on: first, calendar: calendar),
            let lastStart = DesktopMonthCalendar.startOfDay(on: last, calendar: calendar),
            let end = calendar.date(byAdding: .day, value: 1, to: lastStart)
        else {
            return nil
        }
        return DateInterval(start: start, end: end)
    }

    private static func item(for event: AgendaEvent, calendar: Calendar) -> AgendaItem {
        AgendaItem(
            title: event.title,
            timeText: event.isAllDay ? "全天" : clockText(for: event.start, calendar: calendar),
            kind: event.isAllDay ? .allDayEvent : .timedEvent,
            sortDate: event.start
        )
    }

    private static func item(for reminder: AgendaReminder, calendar: Calendar) -> AgendaItem? {
        guard !reminder.isCompleted, let dueDate = reminder.dueDate, let day = dueDay(for: reminder, calendar: calendar) else {
            return nil
        }

        let start = DesktopMonthCalendar.startOfDay(on: day, calendar: calendar) ?? Date.distantPast
        if let hour = dueDate.hour {
            let minute = dueDate.minute ?? 0
            var parts = DateComponents()
            parts.year = day.year
            parts.month = day.month
            parts.day = day.day
            parts.hour = hour
            parts.minute = minute
            let sortDate = calendar.date(from: parts) ?? start
            return AgendaItem(
                title: reminder.title,
                timeText: String(format: "提醒 %d:%02d", hour, minute),
                kind: .reminder,
                sortDate: sortDate
            )
        }

        return AgendaItem(
            title: reminder.title,
            timeText: "提醒",
            kind: .reminder,
            sortDate: start
        )
    }

    private static func dueDay(for reminder: AgendaReminder, calendar: Calendar) -> CivilDate? {
        guard !reminder.isCompleted, let dueDate = reminder.dueDate else {
            return nil
        }
        if let year = dueDate.year, let month = dueDate.month, let day = dueDate.day {
            return CivilDate(year: year, month: month, day: day)
        }
        guard let date = calendar.date(from: dueDate) else {
            return nil
        }
        return DesktopMonthCalendar.civilDate(from: date, calendar: calendar)
    }

    private static func sorted(_ items: [AgendaItem]) -> [AgendaItem] {
        items.sorted { lhs, rhs in
            let leftRank = rank(lhs.kind)
            let rightRank = rank(rhs.kind)
            if leftRank != rightRank {
                return leftRank < rightRank
            }
            if lhs.sortDate != rhs.sortDate {
                return lhs.sortDate < rhs.sortDate
            }
            return lhs.title < rhs.title
        }
    }

    private static func rank(_ kind: AgendaItemKind) -> Int {
        switch kind {
        case .allDayEvent:
            return 0
        case .timedEvent:
            return 1
        case .reminder:
            return 2
        }
    }

    private static func clockText(for date: Date, calendar: Calendar) -> String {
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        return String(format: "%d:%02d", hour, minute)
    }
}
