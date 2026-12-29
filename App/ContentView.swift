import AppKit
import SwiftUI

struct ContentView: View {
    @ObservedObject var access: CalendarAccess
    @State private var otherAppCopies: [URL] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("日历小组件")
                .font(.title.weight(.semibold))

            Text("版本 \(appVersion)")
                .font(.callout)
                .foregroundStyle(.secondary)

            Text("这是配套说明窗口。月历显示在桌面小组件里，会读取系统日历和提醒事项，但不修改它们。这个窗口不用一直开着。")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !otherAppCopies.isEmpty {
                duplicateInstallSection
            }

            permissionSection

            VStack(alignment: .leading, spacing: 10) {
                instruction("1", "按住 Control 键点按墙纸，选择「编辑小组件」。")
                instruction("2", "搜索「日历小组件」，添加大号小组件。")
                instruction("3", "点左右箭头翻月。点年月标题回到本月。")
                instruction("4", "有日程或提醒的日期下方会有圆点。点某一天可选中；非今天会显示白色圆环。有内容时，月历下方列出当天条目。")
                instruction("5", "添加并授权完成后可以退出本应用。之后直接在桌面操作。")
            }

            Text("第一次安装后需要先打开本应用一次，并允许访问日历和提醒事项，小组件才会显示内容。")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(28)
        .frame(width: 460, alignment: .leading)
        .task {
            refreshOtherAppCopies()
            access.refreshStatus()
            await access.requestAccess()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshOtherAppCopies()
            Task { await access.refreshAgenda() }
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0"
    }

    private var duplicateInstallSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("发现另一份相同的应用。请先删掉旧的「桌面月历」或其他重复副本，只保留「应用程序」里的「日历小组件」，否则桌面小组件可能仍指向旧应用。")
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)

            Button("在访达中显示重复应用") {
                NSWorkspace.shared.activateFileViewerSelecting(otherAppCopies)
            }
        }
    }

    private func refreshOtherAppCopies() {
        otherAppCopies = InstalledAppCopies.others()
    }

    private var permissionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(permissionSummary)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 12) {
                if !access.eventsGranted || !access.remindersGranted {
                    Button("请求权限") {
                        Task { await access.requestAccess() }
                    }
                }
                if access.needsSettings {
                    Button("打开系统设置") {
                        access.openSettings()
                    }
                }
            }
        }
    }

    private var permissionSummary: String {
        switch (access.eventsGranted, access.remindersGranted) {
        case (true, true):
            return "已允许读取日历和提醒事项。"
        case (true, false):
            return "已允许读取日历。提醒事项尚未授权，到期提醒不会显示。"
        case (false, true):
            return "已允许读取提醒事项。日历尚未授权，日程不会显示。"
        case (false, false):
            return "尚未允许读取日历和提醒事项。授权前，小组件只显示月历。"
        }
    }

    private func instruction(_ index: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(index)
                .font(.headline)
                .frame(width: 18, alignment: .leading)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
