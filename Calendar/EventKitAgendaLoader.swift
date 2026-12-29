import EventKit
import Foundation

enum EventKitAgendaLoader {
    private static let store = EKEventStore()

    static func load(
        weeks: [MonthWeekRow],
        calendar: Calendar
    ) async -> [CivilDate: [AgendaItem]] {
        if let snapshot = AgendaSnapshotStore.load() {
            return DayAgenda.itemsByDay(
                events: snapshot.events,
                reminders: snapshot.reminders,
                calendar: calendar
            )
        }

        guard let interval = DayAgenda.gridInterval(for: weeks, calendar: calendar) else {
            return [:]
        }
        let records = await fetchRecords(in: interval)
        return DayAgenda.itemsByDay(
            events: records.events,
            reminders: records.reminders,
            calendar: calendar
        )
    }

    static func makeSnapshot(
        around date: Date = Date(),
        calendar: Calendar = DesktopMonthCalendar.makeCalendar()
    ) async -> AgendaSnapshot {
        store.reset()
        let records = await fetchRecords(in: AgendaSyncWindow.interval(around: date, calendar: calendar))
        return AgendaSnapshot(
            generatedAt: date,
            events: records.events,
            reminders: records.reminders
        )
    }

    private static func fetchRecords(
        in interval: DateInterval
    ) async -> (events: [AgendaEvent], reminders: [AgendaReminder]) {
        async let events = loadEvents(in: interval)
        async let reminders = loadReminders(in: interval)
        return (await events, await reminders)
    }

    private static func loadEvents(in interval: DateInterval) async -> [AgendaEvent] {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
            return []
        }

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let predicate = store.predicateForEvents(
                    withStart: interval.start,
                    end: interval.end,
                    calendars: nil
                )
                let events = store.events(matching: predicate).compactMap { event -> AgendaEvent? in
                    guard let start = event.startDate, let end = event.endDate else {
                        return nil
                    }
                    return AgendaEvent(
                        title: event.title ?? "",
                        start: start,
                        end: end,
                        isAllDay: event.isAllDay
                    )
                }
                continuation.resume(returning: events)
            }
        }
    }

    private static func loadReminders(in interval: DateInterval) async -> [AgendaReminder] {
        guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess else {
            return []
        }

        let predicate = store.predicateForIncompleteReminders(
            withDueDateStarting: interval.start,
            ending: interval.end,
            calendars: nil
        )

        return await withCheckedContinuation { continuation in
            store.fetchReminders(matching: predicate) { reminders in
                let mapped = (reminders ?? []).map { reminder in
                    AgendaReminder(
                        title: reminder.title ?? "",
                        dueDate: reminder.dueDateComponents,
                        isCompleted: reminder.isCompleted
                    )
                }
                continuation.resume(returning: mapped)
            }
        }
    }
}
