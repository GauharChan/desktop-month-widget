import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("桌面月历")
                .font(.title.weight(.semibold))

            Text("这是配套说明窗口。月历本身显示在桌面小组件里，不读取日历，也不需要这个窗口一直开着。")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 10) {
                instruction("1", "按住 Control 键点按墙纸，选择「编辑小组件」。")
                instruction("2", "搜索「桌面月历」，添加大号小组件。")
                instruction("3", "点左右箭头翻月。点年月标题或日期区回到本月。")
                instruction("4", "添加完成后可以退出本应用，之后直接在桌面操作。")
            }

            Text("第一次安装后需要先打开本应用一次，小组件才会出现在列表里。")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(28)
        .frame(width: 460, alignment: .leading)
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
