#!/bin/zsh
# 将 Snowlit 3.app 编译打包为通用二进制（macOS 13.0+，Apple Silicon + Intel）到 ~/Applications（或 $1 指定的目录）。
# 双击 Snowlit 3.app 就开始下雪；菜单栏 ❄︎ 图标可打开控制面板。
set -euo pipefail
cd "$(dirname "$0")"

DEST="${1:-$HOME/Applications}"
APP="$DEST/Snowlit 3.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Music"

swiftc -O -target arm64-apple-macos13.0 -Xlinker -dead_strip Sources/*.swift -o "$APP/Contents/MacOS/Snowlit_arm64"
swiftc -O -target x86_64-apple-macos13.0 -Xlinker -dead_strip Sources/*.swift -o "$APP/Contents/MacOS/Snowlit_x86_64"
lipo -create -output "$APP/Contents/MacOS/Snowlit" \
    "$APP/Contents/MacOS/Snowlit_arm64" \
    "$APP/Contents/MacOS/Snowlit_x86_64"
rm -f "$APP/Contents/MacOS/Snowlit_arm64" "$APP/Contents/MacOS/Snowlit_x86_64"
strip -x "$APP/Contents/MacOS/Snowlit"

cp LICENSE "$APP/Contents/Resources/LICENSE.txt"
cp assets/effects/*.wav "$APP/Contents/Resources/"
if [ -d "assets/music" ]; then
    cp -f assets/music/*.mp3 "$APP/Contents/Resources/Music/"
fi
if [ -f "assets/Snowlit.icns" ]; then
    cp -f "assets/Snowlit.icns" "$APP/Contents/Resources/AppIcon.icns"
fi
if [ -f "assets/screensaver_bg.jpg" ]; then
    cp -f "assets/screensaver_bg.jpg" "$APP/Contents/Resources/screensaver_bg.jpg"
fi

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key>
	<string>Snowlit 3</string>
	<key>CFBundleDisplayName</key>
	<string>Snowlit 3</string>
	<key>CFBundleExecutable</key>
	<string>Snowlit</string>
	<key>CFBundleIdentifier</key>
	<string>com.snowtale.desktop</string>
	<key>CFBundleIconFile</key>
	<string>AppIcon</string>
	<key>CFBundleShortVersionString</key>
	<string>3.0.1</string>
	<key>CFBundleVersion</key>
	<string>3.0.1</string>
	<key>CFBundleDevelopmentRegion</key>
	<string>zh_CN</string>
	<key>CFBundleLocalizations</key>
	<array>
		<string>zh_CN</string>
	</array>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>LSMinimumSystemVersion</key>
	<string>13.0</string>
	<key>NSAudioCaptureUsageDescription</key>
	<string>录屏时将系统声音与 Snowlit 的歌曲、礼物音效一起保存到本地视频。</string>
	<key>LSUIElement</key>
	<true/>
	<key>NSHighResolutionCapable</key>
	<true/>
</dict>
</plist>
PLIST

xattr -cr "$APP" >/dev/null 2>&1 || true
codesign --force --sign - --identifier "com.snowtale.desktop" "$APP"
codesign --verify --strict --deep "$APP"

echo "❄︎ 已生成通用安装包（macOS 13.0+ · Apple Silicon + Intel）：$APP"
echo "   双击它（或运行 open \"$APP\"）就可以下雪了。"
