import AppKit
import Foundation

enum InstalledAppCopies {
    static let bundleID = "com.gauhar.DesktopCalendar"
    static let legacyAppName = "桌面月历.app"

    static func others(
        besides current: URL = Bundle.main.bundleURL,
        workspace: NSWorkspace = .shared,
        fileManager: FileManager = .default
    ) -> [URL] {
        let currentPath = normalized(current)
        var found: [URL] = workspace.urlsForApplications(withBundleIdentifier: bundleID)

        let extraCandidates = [
            URL(fileURLWithPath: "/Applications/\(legacyAppName)"),
            fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Applications/\(legacyAppName)")
        ]
        extraCandidates.forEach { url in
            if fileManager.fileExists(atPath: url.path) {
                found.append(url)
            }
        }

        var unique: [URL] = []
        found.forEach { url in
            let resolved = url.resolvingSymlinksInPath().standardizedFileURL
            guard normalized(resolved) != currentPath else {
                return
            }
            guard Bundle(url: resolved)?.bundleIdentifier == bundleID else {
                return
            }
            if !unique.contains(where: { normalized($0) == normalized(resolved) }) {
                unique.append(resolved)
            }
        }
        return unique
    }

    private static func normalized(_ url: URL) -> String {
        url.resolvingSymlinksInPath().standardizedFileURL.path
    }
}
