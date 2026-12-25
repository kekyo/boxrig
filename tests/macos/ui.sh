#!/bin/bash
# Use the public SDK as an Xcode dependency, with no checkout paths in the project.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/app"
cp -R "$1" "$tmp/Boxrig.xcframework"
cp examples/boxrig_term/macos/{Info.plist,main.m,notifications.h,notifications.m} \
    examples/boxrig_term/common/posix_application.{c,h} "$tmp/app"
cp tests/macos/{project.yml,TerminalUITests.m} "$tmp"
cd "$tmp"
xcodegen generate
xcodebuild -project TerminalTests.xcodeproj -scheme Terminal -destination "platform=macOS,arch=$(uname -m)" \
    -derivedDataPath "$tmp/derived" -parallel-testing-enabled NO test
