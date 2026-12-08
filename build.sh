#!/bin/bash
# Build Lumora.app (universal) → ./build/Lumora.app
set -e
cd "$(dirname "$0")"
B=build; APP=$B/Lumora.app
rm -rf $B; mkdir -p $APP/Contents/MacOS $APP/Contents/Resources $B/icon.iconset
swift icon.swift $B/icon.png
for s in 16 32 128 256 512; do
  sips -z $s $s $B/icon.png --out $B/icon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) $B/icon.png --out $B/icon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $B/icon.iconset -o $APP/Contents/Resources/AppIcon.icns
for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -target $arch-apple-macos13.0 -parse-as-library App.swift Engine.swift Info.swift Updater.swift Split.swift -o $B/Lumora-$arch
done
lipo -create $B/Lumora-arm64 $B/Lumora-x86_64 -output $APP/Contents/MacOS/Lumora
cat > $APP/Contents/Info.plist <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Lumora</string>
<key>CFBundleDisplayName</key><string>Lumora</string>
<key>CFBundleIdentifier</key><string>com.thainguyen.lumora</string>
<key>CFBundleExecutable</key><string>Lumora</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.2</string>
<key>CFBundleVersion</key><string>4</string>
<key>NSHumanReadableCopyright</key><string>© 2026 Đỗ Quốc Thái Nguyên. Bảo lưu mọi quyền.</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.photography</string>
<key>NSHighResolutionCapable</key><true/>
<key>CFBundleDocumentTypes</key><array><dict>
  <key>CFBundleTypeName</key><string>Ảnh và PDF</string>
  <key>CFBundleTypeRole</key><string>Viewer</string>
  <key>LSHandlerRank</key><string>Alternate</string>
  <key>LSItemContentTypes</key><array><string>public.image</string><string>com.adobe.pdf</string><string>public.folder</string></array>
</dict></array>
</dict></plist>
PL
codesign --force --deep -s - $APP
echo "Built $APP"
