import AppIntents
import AppKit
import SwiftUI
import WidgetKit

struct MonthView: View {
    var entry: MonthEntry

    private let weekdayTitles = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]

    var body: some View {
        VStack(spacing: 8) {
            header
            weekdayHeader
            calendarGrid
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
        Button(intent: ReturnToCurrentMonthIntent()) {
            VStack(spacing: 0) {
                ForEach(Array(entry.weeks.enumerated()), id: \.offset) { _, week in
                    HStack(spacing: 0) {
                        Text("\(week.weekNumber)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.primary.opacity(0.38))
                            .frame(width: 28)

                        Rectangle()
                            .fill(.primary.opacity(0.16))
                            .frame(width: 1)
                            .padding(.vertical, 4)

                        ForEach(Array(week.days.enumerated()), id: \.offset) { _, day in
                            dayCell(day)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: 28)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityLabel("回到本月")
    }

    private func dayCell(_ day: MonthDayCell) -> some View {
        ZStack {
            if day.isToday {
                todayBadge
            }

            Text("\(day.date.day)")
                .font(.system(size: 13, weight: day.isToday ? .bold : .medium))
                .foregroundStyle(dayColor(day))
                .monospacedDigit()
        }
        .frame(height: 26)
    }

    @ViewBuilder
    private var todayBadge: some View {
        if #available(macOS 15.0, *) {
            Image(nsImage: Self.todayCircleImage)
                .resizable()
                .widgetAccentedRenderingMode(.fullColor)
                .frame(width: 24, height: 24)
        } else {
            Image(nsImage: Self.todayCircleImage)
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
}
