#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/日历小组件.app"
VOLNAME="日历小组件"
STAGE="$ROOT/build/dmg-stage"
RW_DMG="$ROOT/build/日历小组件-rw.dmg"
MOUNT=""
DMG=""

cleanup() {
  if [[ -n "$MOUNT" && -d "$MOUNT" ]]; then
    hdiutil detach "$MOUNT" -quiet -force || true
  fi
  rm -rf "$STAGE" "$RW_DMG"
}
trap cleanup EXIT

if [[ ! -d "$APP" ]]; then
  echo "找不到 $APP，请先完成 Release 构建。" >&2
  exit 1
fi

VERSION="$(defaults read "$APP/Contents/Info" CFBundleShortVersionString)"
if [[ -z "$VERSION" ]]; then
  echo "无法读取应用版本号。" >&2
  exit 1
fi
DMG="$ROOT/build/日历小组件-${VERSION}.dmg"

if [[ -f "$ROOT/packaging/dmg-background-pearl.jpg" ]]; then
  swift "$ROOT/packaging/render-background.swift" "$ROOT/packaging/dmg-background.png" "$ROOT"
  sips -s dpiWidth 144 -s dpiHeight 144 "$ROOT/packaging/dmg-background.png" >/dev/null
fi

if [[ ! -f "$ROOT/packaging/dmg-background.png" ]]; then
  echo "找不到 packaging/dmg-background.png" >&2
  exit 1
fi

if [[ ! -f "$ROOT/packaging/VolumeIcon.icns" ]]; then
  echo "找不到 packaging/VolumeIcon.icns" >&2
  exit 1
fi

detach_volume() {
  local volume_path="$1"
  if [[ -d "$volume_path" ]]; then
    hdiutil detach "$volume_path" -quiet -force || true
  fi
}

detach_volume "/Volumes/$VOLNAME"
setopt local_options null_glob
for volume_path in /Volumes/"$VOLNAME" *; do
  detach_volume "$volume_path"
done

rm -rf "$STAGE" "$RW_DMG" "$DMG"
mkdir -p "$STAGE"

ditto "$APP" "$STAGE/日历小组件.app"
ln -s /Applications "$STAGE/应用程序"
cp "$ROOT/packaging/安装说明.txt" "$STAGE/安装说明.txt"

hdiutil create \
  -volname "$VOLNAME" \
  -srcfolder "$STAGE" \
  -ov \
  -fs HFS+ \
  -format UDRW \
  "$RW_DMG" >/dev/null

ATTACH_OUT="$(hdiutil attach -readwrite -noverify -noautoopen "$RW_DMG")"
MOUNT="$(echo "$ATTACH_OUT" | sed -n 's|.*\(/Volumes/.*\)|\1|p' | tail -n 1)"
if [[ -z "$MOUNT" || ! -d "$MOUNT" ]]; then
  echo "挂载临时磁盘失败" >&2
  echo "$ATTACH_OUT" >&2
  exit 1
fi

mkdir -p "$MOUNT/.background"
cp "$ROOT/packaging/dmg-background.png" "$MOUNT/.background/background.png"

osascript <<EOF
tell application "Finder"
  tell disk "$VOLNAME"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {200, 120, 860, 548}
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 100
    set text size of viewOptions to 13
    set background picture of viewOptions to POSIX file "$MOUNT/.background/background.png"
    set position of item "日历小组件.app" of container window to {180, 186}
    set position of item "应用程序" of container window to {480, 186}
    close
    open
    update without registering applications
    delay 2
    close
  end tell
end tell
EOF

cp "$ROOT/packaging/VolumeIcon.icns" "$MOUNT/.VolumeIcon.icns"
SetFile -a E "$MOUNT/日历小组件.app"
SetFile -a V "$MOUNT/安装说明.txt"
SetFile -a V "$MOUNT/.background"
SetFile -a V "$MOUNT/.VolumeIcon.icns"
SetFile -a C "$MOUNT"

sync
sleep 1

hdiutil detach "$MOUNT" -quiet
MOUNT=""

hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -o "$DMG" >/dev/null
echo "已生成 $DMG"
