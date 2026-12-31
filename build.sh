#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p work/cache
swiftc -O -module-cache-path "$PWD/work/cache" Pressure.swift FeedbackEngine.swift Explore.swift Park.swift Ride.swift Arcade.swift School.swift Physics.swift SkateAudio.swift Tests.swift -o work/tests
work/tests
app="V10.5 SLIP.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Slip</string>
<key>CFBundleIdentifier</key><string>studio.jmv.Slip.session105</string>
<key>CFBundleName</key><string>V10.5 SLIP</string>
<key>CFBundleShortVersionString</key><string>10.5.1</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
swiftc -j 5 -O -parse-as-library -target arm64-apple-macosx14.0 -module-cache-path "$PWD/work/cache" -D SLIP_ARCADE -D SLIP_BALANCE Pressure.swift FeedbackEngine.swift Explore.swift Park.swift Ride.swift Physics.swift Arcade.swift School.swift Visuals/*.swift UI/*.swift SkateAudio.swift Performance.swift PracticeScene.swift Slip.swift -o "$app/Contents/MacOS/Slip"
bash Visuals/embed-assets.sh "$app"
codesign --verify --no-strict "$app"
