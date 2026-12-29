import AppKit
import EventKit
import Foundation
import WidgetKit

@MainActor
final class CalendarAccess: ObservableObject {
    @Published private(set) var eventsStatus = EKEventStore.authorizationStatus(for: .event)
    @Published private(set) var remindersStatus = EKEventStore.authorizationStatus(for: .reminder)

    private let store = EKEventStore()
    private var observer: NSObjectProtocol?

    var eventsGranted: Bool { eventsStatus == .fullAccess }
    var remindersGranted: Bool { remindersStatus == .fullAccess }
    var needsSettings: Bool {
        eventsStatus == .denied || eventsStatus == .restricted
            || remindersStatus == .denied || remindersStatus == .restricted
    }

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: store,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshAgenda()
            }
        }
    }

    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func refreshStatus() {
        eventsStatus = EKEventStore.authorizationStatus(for: .event)
        remindersStatus = EKEventStore.authorizationStatus(for: .reminder)
    }

    func requestAccess() async {
        if eventsStatus != .fullAccess {
            _ = try? await store.requestFullAccessToEvents()
        }
        if remindersStatus != .fullAccess {
            _ = try? await store.requestFullAccessToReminders()
        }
        store.reset()
        refreshStatus()
        await refreshAgenda()
    }

    func refreshAgenda() async {
        refreshStatus()
        guard eventsGranted || remindersGranted else {
            try? AgendaSnapshotStore.clear()
            reloadWidgets()
            return
        }

        let snapshot = await EventKitAgendaLoader.makeSnapshot()
        try? AgendaSnapshotStore.save(snapshot)
        reloadWidgets()
    }

    func openSettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Calendars",
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars"
        ]
        _ = candidates.compactMap(URL.init(string:)).first { NSWorkspace.shared.open($0) }
        if remindersStatus != .fullAccess {
            let reminderURLs = [
                "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Reminders",
                "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders"
            ]
            _ = reminderURLs.compactMap(URL.init(string:)).first { NSWorkspace.shared.open($0) }
        }
    }

    func reloadWidgets() {
        WidgetCenter.shared.reloadTimelines(ofKind: MonthNavigation.widgetKind)
    }
}
