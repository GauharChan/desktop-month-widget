import AppIntents
import AppKit
import SwiftUI
import WidgetKit

struct MonthView: View {
    var entry: MonthEntry

    private let weekdayTitles = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
    private let visibleItemLimit = 4

    var body: some View {
        VStack(spacing: 8) {
            header
            weekdayHeader
            calendarGrid
            agendaList
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .containerBackground(for: .widget) {
            Color.clear
        }
    }

    private var header: some View {
        HStack {
            Button(intent: ShiftMonthIntent(delta: -1)) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("上个月")

            Spacer(minLength: 8)

            Button(intent: ReturnToCurrentMonthIntent()) {
                Text(verbatim: "\(entry.browsed.year)年\(entry.browsed.month)月")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("回到本月")

            Spacer(minLength: 8)

            Button(intent: ShiftMonthIntent(delta: 1)) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("下个月")
        }
    }

    private var weekdayHeader: some View {
        Button(intent: ReturnToCurrentMonthIntent()) {
            HStack(spacing: 0) {
                Color.clear
                    .frame(width: 28)
                ForEach(weekdayTitles, id: \.self) { title in
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityLabel("回到本月")
    }

    private var calendarGrid: some View {
        VStack(spacing: 0) {
            ForEach(Array(entry.weeks.enumerated()), id: \.offset) { _, week in
                HStack(spacing: 0) {
                    Button(intent: ReturnToCurrentMonthIntent()) {
                        Text("\(week.weekNumber)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.primary.opacity(0.38))
                            .frame(width: 28, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("回到本月")

                    Rectangle()
                        .fill(.primary.opacity(0.16))
                        .frame(width: 1)
                        .padding(.vertical, 4)

                    ForEach(Array(week.days.enumerated()), id: \.offset) { _, day in
                        Button(intent: SelectDayIntent(date: day.date)) {
                            dayCell(day)
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(dayAccessibilityLabel(day))
                    }
                }
                .frame(height: 32)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var agendaList: some View {
        if let selectedDay = entry.selectedDay {
            let items = entry.itemsByDay[selectedDay] ?? []
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(items.prefix(visibleItemLimit).enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(item.timeText)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.secondary)
                                .frame(width: 52, alignment: .leading)
                            Text(item.title)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                    }
                    if items.count > visibleItemLimit {
                        Text("还有 \(items.count - visibleItemLimit) 项")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 2)
            }
        }
    }

    private func dayCell(_ day: MonthDayCell) -> some View {
        let selected = entry.selectedDay == day.date
        let hasContent = !(entry.itemsByDay[day.date] ?? []).isEmpty

        return VStack(spacing: 1) {
            ZStack {
                if day.isToday {
                    todayBadge
                } else if selected {
                    selectionRing
                }

                Text("\(day.date.day)")
                    .font(.system(size: 13, weight: day.isToday ? .bold : .medium))
                    .foregroundStyle(dayColor(day))
                    .monospacedDigit()
            }
            .frame(width: 24, height: 24)

            Circle()
                .fill(hasContent ? Color.primary.opacity(0.72) : Color.clear)
                .frame(width: 4, height: 4)
        }
        .frame(height: 30)
    }

    @ViewBuilder
    private var todayBadge: some View {
        badgeImage(Self.todayCircleImage)
    }

    @ViewBuilder
    private var selectionRing: some View {
        badgeImage(Self.selectionRingImage)
    }

    @ViewBuilder
    private func badgeImage(_ image: NSImage) -> some View {
        if #available(macOS 15.0, *) {
            Image(nsImage: image)
                .resizable()
                .widgetAccentedRenderingMode(.fullColor)
                .frame(width: 24, height: 24)
        } else {
            Image(nsImage: image)
                .resizable()
                .frame(width: 24, height: 24)
        }
    }

    private static let todayCircleImage: NSImage = {
        let image = NSImage(size: NSSize(width: 48, height: 48), flipped: false) { rect in
            NSColor(calibratedRed: 0.98, green: 0.23, blue: 0.19, alpha: 1).setFill()
            NSBezierPath(ovalIn: rect).fill()
            return true
        }
        image.isTemplate = false
        return image
    }()

    private static let selectionRingImage: NSImage = {
        let image = NSImage(size: NSSize(width: 48, height: 48), flipped: false) { rect in
            NSColor.white.setStroke()
            let path = NSBezierPath(ovalIn: rect.insetBy(dx: 3.5, dy: 3.5))
            path.lineWidth = 3
            path.stroke()
            return true
        }
        image.isTemplate = false
        return image
    }()

    private func dayColor(_ day: MonthDayCell) -> Color {
        if day.isToday {
            return Color(white: 0.08)
        }
        if !day.belongsToBrowsedMonth {
            return Color.primary.opacity(0.38)
        }
        if day.isWeekend {
            return .secondary
        }
        return .primary
    }

    private func dayAccessibilityLabel(_ day: MonthDayCell) -> String {
        var parts = ["\(day.date.month)月\(day.date.day)日"]
        if day.isToday {
            parts.append("今天")
        }
        if entry.selectedDay == day.date {
            parts.append("已选中")
        }
        if !(entry.itemsByDay[day.date] ?? []).isEmpty {
            parts.append("有日程或提醒")
        }
        return parts.joined(separator: "，")
    }
}
