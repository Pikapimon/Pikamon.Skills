#!/bin/zsh
# run-demo.sh <simulator name or UDID>: builds the demo without an Xcode project and launches it.
# The simulator must already be booted. MIN_IOS sets the deployment target (default 26.0).
set -eu
here=${0:A:h}; assets=$here/../assets
device=${1:?usage: run-demo.sh <simulator name or UDID>}; min=${MIN_IOS:-26.0}
app=$(mktemp -d)/CardZoomDemo.app; mkdir -p $app
xcrun --sdk iphonesimulator swiftc -swift-version 6 -parse-as-library -target arm64-apple-ios$min-simulator \
  $assets/CardZoom.swift $assets/CardZoomViews.swift $assets/demo/DemoApp.swift -o $app/CardZoomDemo
cat > $app/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.example.CardZoomDemo</string>
<key>CFBundleExecutable</key><string>CardZoomDemo</string>
<key>CFBundleName</key><string>CardZoomDemo</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>MinimumOSVersion</key><string>$min</string>
<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/></dict>
<key>UISupportedInterfaceOrientations</key><array>
<string>UIInterfaceOrientationPortrait</string><string>UIInterfaceOrientationPortraitUpsideDown</string>
<string>UIInterfaceOrientationLandscapeLeft</string><string>UIInterfaceOrientationLandscapeRight</string></array>
</dict></plist>
PLIST
codesign --force --sign - $app >/dev/null 2>&1
xcrun simctl install $device $app
xcrun simctl launch --terminate-running-process $device com.example.CardZoomDemo
