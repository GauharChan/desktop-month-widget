import Foundation

struct DaySelectionSession: Equatable {
    var date: CivilDate
    var operatedOn: CivilDate
}

enum DaySelection {
    static func displayed(
        session: DaySelectionSession?,
        today: CivilDate,
        weeks: [MonthWeekRow]
    ) -> CivilDate? {
        guard let session, session.operatedOn == today else {
            return nil
        }
        let visible = weeks.flatMap(\.days).contains { $0.date == session.date }
        return visible ? session.date : nil
    }
}

struct DaySelectionStore {
    private enum Key {
        static let year = "select.year"
        static let month = "select.month"
        static let day = "select.day"
        static let operatedYear = "select.operatedYear"
        static let operatedMonth = "select.operatedMonth"
        static let operatedDay = "select.operatedDay"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    func load() -> DaySelectionSession? {
        guard
            defaults.object(forKey: Key.year) != nil,
            defaults.object(forKey: Key.month) != nil,
            defaults.object(forKey: Key.day) != nil,
            defaults.object(forKey: Key.operatedYear) != nil,
            defaults.object(forKey: Key.operatedMonth) != nil,
            defaults.object(forKey: Key.operatedDay) != nil
        else {
            return nil
        }

        return DaySelectionSession(
            date: CivilDate(
                year: defaults.integer(forKey: Key.year),
                month: defaults.integer(forKey: Key.month),
                day: defaults.integer(forKey: Key.day)
            ),
            operatedOn: CivilDate(
                year: defaults.integer(forKey: Key.operatedYear),
                month: defaults.integer(forKey: Key.operatedMonth),
                day: defaults.integer(forKey: Key.operatedDay)
            )
        )
    }

    func save(_ session: DaySelectionSession?) {
        guard let session else {
            [
                Key.year,
                Key.month,
                Key.day,
                Key.operatedYear,
                Key.operatedMonth,
                Key.operatedDay
            ].forEach(defaults.removeObject(forKey:))
            return
        }

        defaults.set(session.date.year, forKey: Key.year)
        defaults.set(session.date.month, forKey: Key.month)
        defaults.set(session.date.day, forKey: Key.day)
        defaults.set(session.operatedOn.year, forKey: Key.operatedYear)
        defaults.set(session.operatedOn.month, forKey: Key.operatedMonth)
        defaults.set(session.operatedOn.day, forKey: Key.operatedDay)
    }
}
