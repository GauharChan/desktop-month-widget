# 桌面月历

本机自用的 macOS 大号桌面小组件。它使用系统液态玻璃背景显示月历，可在小组件里直接翻月，不读取日历，也不修改系统日历。

## 环境

- macOS 14 或更高版本
- 本机已安装的 Xcode

## 构建

在项目目录执行：

```bash
xcodebuild -project DesktopCalendar.xcodeproj -scheme DesktopCalendar -configuration Release -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData CODE_SIGN_IDENTITY=- build
rm -rf "build/桌面月历.app"
ditto "build/DerivedData/Build/Products/Release/桌面月历.app" "build/桌面月历.app"
```

运行单元测试：

```bash
xcodebuild -project DesktopCalendar.xcodeproj -scheme DesktopCalendar -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData CODE_SIGN_IDENTITY=- build-for-testing
xcrun xctest build/DerivedData/Build/Products/Debug/MonthCalendarTests.xctest
```

## 添加小组件

1. 打开 `build/桌面月历.app` 一次。安装后必须先启动配套应用，小组件才会出现在列表里。
2. 按住 Control 键点按墙纸，选择「编辑小组件」。
3. 搜索「桌面月历」，添加大号小组件。
4. 添加完成后可以退出配套应用。之后直接在桌面操作。

## 操作

- 点左右箭头：向前或向后翻一个月，可连续跨年。
- 点年月标题或日期区：回到本月。已经在本月时，画面不变。
- 这些操作都留在小组件里，不会打开窗口，也不会选中某一天。
- 桌面和通知中心里的多份「桌面月历」共用同一个浏览月。
- 翻到其他月份后，当天会保留该浏览月；到了下一个本地日期，小组件回到本月。系统调度可能让画面稍晚更新。

## 验收

把今天当作 2026 年 12 月 28 日时，大号月历应显示：

- 从 2026 年 11 月 29 日到 2027 年 1 月 9 日的六行日期
- 左侧周数依次为 48、49、50、51、52、1
- 只有 28 日带红色实心圆

桌面操作验收：

1. 首次打开应用，添加小组件后退出应用。
2. 在 2026 年 12 月连点两次右箭头，应显示 2027 年 2 月。
3. 分别点年月标题和日期区，都应回到本月。
4. 上述操作全程不应弹出配套应用窗口。
5. 再添加一份小组件，翻月后两份在刷新后应显示同一个浏览月。
