#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
name=KKMenuFold
config=.signing.local.plist
flags=(-swift-version 6 -target "$(uname -m)-apple-macosx14.0")
mode="${1:-release}"
case "$mode" in
    release) flags+=(-O) ;;
    test) name=KKMenuFoldTest; flags+=(-D SMOKE Tests/Smoke.swift) ;;
    screenshots) name=KKMenuFoldPreview; flags+=(-D SCREENSHOTS Tests/Screenshots.swift) ;;
    *) echo "Usage: ./build.sh [release|test|screenshots]" >&2; exit 2 ;;
esac

mkdir -p build
stage=$(mktemp -d "$PWD/build/.stage.XXXXXXXX")
trap 'if [[ -d "$stage" ]]; then mv "$stage" "$(mktemp -d)/"; fi' EXIT
app="$stage/$name.app"
plist="$app/Contents/Info.plist"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Info.plist "$plist"
if [[ "$mode" != release ]]; then
    plutil -replace CFBundleIdentifier -string "io.github.xinkyy.$name" "$plist"
elif [[ -f "$config" ]]; then
    plutil -replace CFBundleIdentifier -string "$(plutil -extract bundleID raw "$config")" "$plist"
fi
swift Tools/Icon.swift "$stage/KKMenuFold.iconset"
iconutil -c icns "$stage/KKMenuFold.iconset" -o "$app/Contents/Resources/KKMenuFold.icns"
swiftc "${flags[@]}" Sources/*.swift -o "$app/Contents/MacOS/KKMenuFold"
if [[ "$mode" == release ]]; then
    ./Tools/sign-release.sh "$app" "$config"
else
    codesign --force --sign - "$app"
fi
codesign --verify --strict "$app"

output="$PWD/build/$name.app"
if [[ -e "$output" ]]; then
    mv "$output" "$(mktemp -d)/$name.app"
fi
mv "$app" "$output"
if [[ "$mode" == release ]]; then
    printf '%s\n' "$output"
else
    "$output/Contents/MacOS/KKMenuFold"
fi
