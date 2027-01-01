#!/bin/bash
# 建置「Wi-Fi 自動登入.app」。需要 Xcode，只用它的命令列工具。
#   ./build.sh            開發版 → build/
#   ./build.sh --release  公開版 → build/release/，用固定的自簽憑證，更新後權限才會保留（開發憑證的名稱含個人信箱，不放進公開的檔案）
# 公開版建好後，用 python3 -I tools/make-appcast.py 產生 DMG 和更新清單。
set -euo pipefail
cd "$(dirname "$0")"

# SwiftUI 的巨集外掛只在完整的 Xcode 裡，Command Line Tools 沒有。
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

NAME="Wi-Fi 自動登入.app"
if [ "${1:-}" = "--release" ]; then
    OUT=build/release; IDENTITY="${SIGN_IDENTITY:-WiFiAutoLogin Release Signing}"
else
    # 用固定的開發憑證簽章，重新建置後定位權限才不會失效；沒有憑證時改用臨時簽章。
    OUT=build; IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk '/Apple Development/ {print $2; exit}')}"; IDENTITY="${IDENTITY:--}"
fi

# 「文件」由 iCloud 管理，會加延伸屬性讓簽章失敗；先在暫存區組好、簽好再搬回來。
STAGE="$(mktemp -d)"; trap 'rm -rf "$STAGE"' EXIT
APP="$STAGE/$NAME"; CONTENTS="$APP/Contents"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources" "$CONTENTS/Frameworks"

# 更新用的 Sparkle：只留 Apple 晶片、用得到的語言；App 不在沙盒裡，不需要它的 XPC 服務。
SPARKLE="$CONTENTS/Frameworks/Sparkle.framework"
ditto --norsrc --noextattr Vendor/Sparkle/Sparkle.framework "$SPARKLE"
rm -rf "$SPARKLE"/{Headers,PrivateHeaders,Modules,XPCServices} "$SPARKLE"/Versions/B/{Headers,PrivateHeaders,Modules,XPCServices}
find "$SPARKLE/Versions/B" -name '*.lproj' ! -name Base.lproj ! -name en.lproj ! -name zh_TW.lproj -prune -exec rm -rf {} +
for file in "$SPARKLE/Versions/B/"{Sparkle,Autoupdate,Updater.app/Contents/MacOS/Updater}; do lipo "$file" -thin arm64 -output "$file"; done
cp Vendor/Sparkle/LICENSE "$CONTENTS/Resources/Sparkle-License.txt"

swiftc -F Vendor/Sparkle -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
    -file-prefix-map "$PWD=." -O -swift-version 5 -target arm64-apple-macos14.0 \
    -o "$CONTENTS/MacOS/WiFiAutoLogin" Sources/*.swift Sources/Core/*.swift
strip -x "$CONTENTS/MacOS/WiFiAutoLogin"
cp Info.plist "$CONTENTS/Info.plist"

ICONSET="$STAGE/AppIcon.iconset"; mkdir "$ICONSET"
for size in 16 32 128 256 512; do
    sips -z $size $size Resources/app.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z $double $double Resources/app.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$CONTENTS/Resources/AppIcon.icns"

xattr -cr "$APP"
codesign --force --sign "$IDENTITY" "$SPARKLE/Versions/B/Autoupdate" "$SPARKLE/Versions/B/Updater.app" "$SPARKLE" 2>/dev/null
codesign --force --sign "$IDENTITY" "$APP" 2>/dev/null
codesign --verify --deep --strict "$APP"
mkdir -p "$OUT"; rm -rf "${OUT:?}/$NAME"; ditto "$APP" "$OUT/$NAME"
echo "Built: $OUT/$NAME"
