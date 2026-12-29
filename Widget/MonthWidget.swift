import SwiftUI
import WidgetKit

struct MonthEntry: TimelineEntry {
    let date: Date
    let today: CivilDate
    let browsed: BrowsedMonth
    let weeks: [MonthWeekRow]
    let itemsByDay: [CivilDate: [AgendaItem]]
    let selectedDay: CivilDate?
}

struct MonthProvider: TimelineProvider {
    func placeholder(in context: Context) -> MonthEntry {
        entry(at: Date(), itemsByDay: [:])
    }

    func getSnapshot(in context: Context, completion: @escaping (MonthEntry) -> Void) {
        Task {
            completion(await loadedEntry(at: Date()))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MonthEntry>) -> Void) {
        Task {
            let now = Date()
            let calendar = DesktopMonthCalendar.makeCalendar()
            let dates = MonthTimeline.dates(startingAt: now, calendar: calendar)
            var entries: [MonthEntry] = []
            for date in dates {
                entries.append(await loadedEntry(at: date))
            }
            completion(Timeline(entries: entries, policy: .after(dates.last ?? now)))
        }
    }

    private func loadedEntry(at date: Date) async -> MonthEntry {
        let calendar = DesktopMonthCalendar.makeCalendar()
        let today = DesktopMonthCalendar.civilDate(from: date, calendar: calendar)
        let browsed = MonthBrowsing.displayedMonth(
            session: MonthNavigation.store().load(),
            today: today
        )
        let weeks = DesktopMonthCalendar.grid(browsed: browsed, today: today, calendar: calendar)
        let snapshot = AgendaSnapshotStore.load()
        let itemsByDay = DayAgenda.itemsByDay(
            events: snapshot?.events ?? [],
            reminders: snapshot?.reminders ?? [],
            calendar: calendar
        )
        return entry(at: date, itemsByDay: itemsByDay)
    }

    private func entry(at date: Date, itemsByDay: [CivilDate: [AgendaItem]]) -> MonthEntry {
        let calendar = DesktopMonthCalendar.makeCalendar()
        let today = DesktopMonthCalendar.civilDate(from: date, calendar: calendar)
        let browsed = MonthBrowsing.displayedMonth(
            session: MonthNavigation.store().load(),
            today: today
        )
        let weeks = DesktopMonthCalendar.grid(browsed: browsed, today: today, calendar: calendar)
        return MonthEntry(
            date: date,
            today: today,
            browsed: browsed,
            weeks: weeks,
            itemsByDay: itemsByDay,
            selectedDay: MonthNavigation.displayedSelection(today: today, weeks: weeks)
        )
    }
}

struct MonthWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: MonthNavigation.widgetKind, provider: MonthProvider()) { entry in
            MonthView(entry: entry)
        }
        .configurationDisplayName("日历小组件")
        .description("在桌面查看月历、翻月，并查看当天日程和提醒。")
        .supportedFamilies([.systemLarge])
        .containerBackgroundRemovable(true)
    }
}
