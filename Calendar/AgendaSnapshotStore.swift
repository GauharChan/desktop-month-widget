import Foundation

struct AgendaSnapshot: Equatable, Codable {
    var generatedAt: Date
    var events: [AgendaEvent]
    var reminders: [AgendaReminder]
}

enum AgendaSnapshotStore {
    static let fileName = "agenda-snapshot.json"
    static let hostBundleID = "com.gauhar.DesktopCalendar"

    static func realHomeDirectory() -> URL {
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    static func directoryURL(fileManager: FileManager = .default) -> URL {
        #if WIDGET_EXTENSION
        return realHomeDirectory()
            .appendingPathComponent("Library/Containers/\(hostBundleID)/Data/Library/Application Support", isDirectory: true)
        #else
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? realHomeDirectory().appendingPathComponent("Library/Application Support", isDirectory: true)
        return base
        #endif
    }

    static func fileURL(fileManager: FileManager = .default, directory: URL? = nil) -> URL {
        (directory ?? directoryURL(fileManager: fileManager)).appendingPathComponent(fileName)
    }

    static func save(
        _ snapshot: AgendaSnapshot,
        fileManager: FileManager = .default,
        directory: URL? = nil
    ) throws {
        let directory = directory ?? directoryURL(fileManager: fileManager)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: fileURL(fileManager: fileManager, directory: directory), options: .atomic)
    }

    static func load(fileManager: FileManager = .default, directory: URL? = nil) -> AgendaSnapshot? {
        let url = fileURL(fileManager: fileManager, directory: directory)
        guard let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(AgendaSnapshot.self, from: data)
    }

    static func clear(fileManager: FileManager = .default, directory: URL? = nil) throws {
        let url = fileURL(fileManager: fileManager, directory: directory)
        guard fileManager.fileExists(atPath: url.path) else {
            return
        }
        try fileManager.removeItem(at: url)
    }
}

enum AgendaSyncWindow {
    static func interval(around date: Date, calendar: Calendar) -> DateInterval {
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
        let start = calendar.date(byAdding: .month, value: -12, to: monthStart) ?? date
        let end = calendar.date(byAdding: .month, value: 18, to: monthStart) ?? date
        return DateInterval(start: start, end: end)
    }
}
