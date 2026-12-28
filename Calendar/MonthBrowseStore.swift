import Foundation

struct MonthBrowseStore {
    private enum Key {
        static let year = "browse.year"
        static let month = "browse.month"
        static let dayYear = "browse.dayYear"
        static let dayMonth = "browse.dayMonth"
        static let day = "browse.day"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    func load() -> BrowseSession? {
        guard
            defaults.object(forKey: Key.year) != nil,
            defaults.object(forKey: Key.month) != nil,
            defaults.object(forKey: Key.dayYear) != nil,
            defaults.object(forKey: Key.dayMonth) != nil,
            defaults.object(forKey: Key.day) != nil
        else {
            return nil
        }

        return BrowseSession(
            month: BrowsedMonth(
                year: defaults.integer(forKey: Key.year),
                month: defaults.integer(forKey: Key.month)
            ),
            operatedOn: CivilDate(
                year: defaults.integer(forKey: Key.dayYear),
                month: defaults.integer(forKey: Key.dayMonth),
                day: defaults.integer(forKey: Key.day)
            )
        )
    }

    func save(_ session: BrowseSession?) {
        guard let session else {
            [Key.year, Key.month, Key.dayYear, Key.dayMonth, Key.day].forEach(defaults.removeObject(forKey:))
            return
        }

        defaults.set(session.month.year, forKey: Key.year)
        defaults.set(session.month.month, forKey: Key.month)
        defaults.set(session.operatedOn.year, forKey: Key.dayYear)
        defaults.set(session.operatedOn.month, forKey: Key.dayMonth)
        defaults.set(session.operatedOn.day, forKey: Key.day)
    }
}
