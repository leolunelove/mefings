#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
version=${1:-1.0.0}
build=${2:-10}
vendor=${SPARKLE_DIR:-vendor}
out=${OUTPUT_DIR:-dist}
app="$out/mefings.app"
mkdir -p "$app/Contents/"{MacOS,Resources,Frameworks}
ditto "$vendor/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
cp Icon.icns "$app/Contents/Resources/"
cp "$vendor/LICENSE" "$app/Contents/Resources/Sparkle-LICENSE"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>fun.leolune.mefings</string>
<key>CFBundleName</key><string>mefings</string>
<key>CFBundleExecutable</key><string>mefings</string>
<key>CFBundleIconFile</key><string>Icon</string>
<key>CFBundleVersion</key><string>$build</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>SUFeedURL</key><string>https://github.com/leolunelove/mefings/releases/latest/download/appcast.xml</string>
<key>SUPublicEDKey</key><string>ZdcMPaiMqA0lzNDAhFanOaH/BCGzelxcIJiKds33z3E=</string>
<key>SUEnableAutomaticChecks</key><true/>
<key>SUAutomaticallyUpdate</key><false/>
</dict></plist>
PLIST
swiftc -O -target arm64-apple-macos14.0 -F "$vendor" -framework Sparkle \
  -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
  Inventory.swift Editor.swift Mefings.swift -o "$app/Contents/MacOS/mefings"
codesign --force -s - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent --norsrc "$app" "$out/mefings-$version.zip"
