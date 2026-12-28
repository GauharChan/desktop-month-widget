import SwiftUI
import WidgetKit

struct MonthEntry: TimelineEntry {
    let date: Date
    let today: CivilDate
    let browsed: BrowsedMonth
    let weeks: [MonthWeekRow]
}

struct MonthProvider: TimelineProvider {
    func placeholder(in context: Context) -> MonthEntry {
        entry(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (MonthEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MonthEntry>) -> Void) {
        let now = Date()
        let calendar = DesktopMonthCalendar.makeCalendar()
        let dates = MonthTimeline.dates(startingAt: now, calendar: calendar)
        let entries = dates.map(entry(at:))
        completion(Timeline(entries: entries, policy: .after(dates.last ?? now)))
    }

    private func entry(at date: Date) -> MonthEntry {
        let calendar = DesktopMonthCalendar.makeCalendar()
        let today = DesktopMonthCalendar.civilDate(from: date, calendar: calendar)
        let browsed = MonthBrowsing.displayedMonth(
            session: MonthNavigation.store().load(),
            today: today
        )
        return MonthEntry(
            date: date,
            today: today,
            browsed: browsed,
            weeks: DesktopMonthCalendar.grid(browsed: browsed, today: today, calendar: calendar)
        )
    }
}

struct MonthWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: MonthNavigation.widgetKind, provider: MonthProvider()) { entry in
            MonthView(entry: entry)
        }
        .configurationDisplayName("桌面月历")
        .description("在桌面查看月历，并直接翻月。")
        .supportedFamilies([.systemLarge])
        .containerBackgroundRemovable(true)
    }
}
