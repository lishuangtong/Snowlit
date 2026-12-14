#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
dest="${1:-$PWD/../Snowlit/3.0.1}"
mkdir -p "$dest"
dest="$(cd "$dest"; pwd)"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
zsh make-app.sh "$dest"
app="$dest/Snowlit 3.app"
exe="$app/Contents/MacOS/Snowlit"
lipo "$exe" -verify_arch arm64 x86_64
vtool -show-build "$exe"
for f in LICENSE.txt AppIcon.icns screensaver_bg.jpg santa-{0..6}.wav; do
    test -s "$app/Contents/Resources/$f"
done
test "$(find "$app/Contents/Resources/Music" -name '*.mp3' | wc -l)" -eq 5
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")"
base="Snowlit-$version-Universal"
ditto -c -k --keepParent "$app" "$dest/$base.zip"
unzip -tq "$dest/$base.zip"
mkdir "$temp/stage"
ditto "$app" "$temp/stage/Snowlit 3.app"
ln -s /Applications "$temp/stage/Applications"
cp Install.txt "$temp/stage/安装说明.txt"
hdiutil create -ov -volname "Snowlit $version" -fs HFS+ -srcfolder "$temp/stage" -format UDZO "$dest/$base.dmg"
hdiutil verify "$dest/$base.dmg"
cd "$dest"
shasum -a 256 "$base.dmg" "$base.zip" > SHA256SUMS.txt
