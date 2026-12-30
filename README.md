# 日历小组件

macOS 大号桌面小组件。它使用系统液态玻璃背景显示月历，可在小组件里直接翻月，并只读同步系统「日历」中的日程和「提醒事项」中未完成、且带截止日期的提醒。它不修改系统日历。

当前版本：**0.1.0**

![预览图片](./images/preview.png)

## 环境

- macOS 14 或更高版本
- 本机已安装的 Xcode

## 构建

在项目目录执行：

```bash
xcodebuild -project DesktopCalendar.xcodeproj -scheme DesktopCalendar -configuration Release -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData CODE_SIGN_IDENTITY=- build
rm -rf "build/日历小组件.app"
ditto "build/DerivedData/Build/Products/Release/日历小组件.app" "build/日历小组件.app"
```

运行单元测试：

```bash
xcodebuild -project DesktopCalendar.xcodeproj -scheme DesktopCalendar -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData CODE_SIGN_IDENTITY=- build-for-testing
xcrun xctest build/DerivedData/Build/Products/Debug/MonthCalendarTests.xctest
```

## 版本

对外版本号以 Xcode 工程里的 `MARKETING_VERSION` 为准，当前是 `0.1.0`。`CURRENT_PROJECT_VERSION` 是构建号，当前是 `1`。

以后每次准备分发新安装包，都必须同时提高这两个值，例如下一版改为 `0.1.1` 和 `2`。不要只改代码、不改版本号。应用窗口、安装包文件名都会读取这个版本号。

应用文件名保持 `日历小组件.app`，Bundle ID 保持 `com.gauhar.DesktopCalendar`。更换文件名或 Bundle ID 会被系统当成另一份应用。

## 分发给其他人

当前安装包未做 Apple 公证。生成拖动安装窗口的 DMG：

```bash
# 先按上面的步骤完成 Release 构建
packaging/make-dmg.sh
```

脚本会写入浅色背景、产品名、红色拖动箭头、左侧应用、右侧「应用程序」，并隐藏安装说明。输出文件是 `build/日历小组件-0.1.0.dmg`。

对方安装：

1. 如果以前安装过「桌面月历」，先把它从「应用程序」里删掉。
2. 打开对应版本的 DMG，把「日历小组件」拖到「应用程序」。若已有同名应用，选择替换。
3. 启动应用。若系统提示无法验证开发者，到「系统设置 › 隐私与安全性」点击「仍要打开」。
4. 允许访问日历和提醒事项，再添加大号小组件。更新后需要再打开一次配套应用；若系统再次询问权限，需要重新允许。

## 添加小组件

1. 打开 `build/日历小组件.app` 一次。安装后必须先启动配套应用，小组件才会出现在列表里。
2. 按系统提示允许访问日历和提醒事项。若之前拒绝过，可在配套应用里再次请求，或打开系统设置。
3. 按住 Control 键点按墙纸，选择「编辑小组件」。
4. 搜索「日历小组件」，添加大号小组件。
5. 添加完成后可以退出配套应用。之后直接在桌面操作。配套应用会把已授权读到的日程和提醒同步给小组件。配套应用退出后，小组件继续显示上次同步的内容；系统日历有变化时，重新打开配套应用即可更新。

## 操作

- 点左右箭头：向前或向后翻一个月，可连续跨年。
- 点年月标题或星期行：回到本月。已经在本月时，画面不变。
- 点某一天：选中该日。非今天会显示白色圆环；今天仍用红色实心圆。
- 当天有日程或到期提醒时，日期数字下方显示圆点。选中日有内容时，月历下方列出当天条目；没有内容时只保留选中效果。
- 这些操作都留在小组件里，不会打开窗口。
- 桌面和通知中心里的多份「日历小组件」共用同一个浏览月和选中日。
- 翻到其他月份后，当天会保留该浏览月；到了下一个本地日期，小组件回到本月，并清除选中日。系统调度可能让画面稍晚更新。

## 验收

把今天当作 2026 年 12 月 28 日时，大号月历应显示：

- 从 2026 年 11 月 29 日到 2027 年 1 月 9 日的六行日期
- 左侧周数依次为 48、49、50、51、52、1
- 只有 28 日带红色实心圆

桌面操作验收：

1. 首次打开应用，允许日历和提醒事项访问，添加小组件后退出应用。
2. 系统日历或提醒事项中已有内容的日期，数字下方应出现圆点。若刚改过日历，先重新打开一次配套应用。
3. 点一个非今天的日期，应出现白色圆环；若该日有内容，月历下方应列出当天条目。
4. 点一个没有内容的日期，只保留选中效果，不出现详情列表。
5. 在 2026 年 12 月连点两次右箭头，应显示 2027 年 2 月。
6. 点年月标题，应回到本月。
7. 上述操作全程不应弹出配套应用窗口。
8. 再添加一份小组件，翻月后两份在刷新后应显示同一个浏览月。

## 许可证

本项目使用 [MIT License](LICENSE)。
