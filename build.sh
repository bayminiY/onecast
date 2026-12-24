#!/bin/bash
set -eu
cd "$(dirname "$0")"
arch="$(uname -m)"
output="$PWD/build"
cache="${TMPDIR:-/tmp}/onecast-modules"
mkdir -p "$cache" "$output"
flags=(-target "$arch-apple-macos13.0" -module-cache-path "$cache" -swift-version 5)
if [[ "${1:-}" == "test" ]]; then
    scratch="$(mktemp -d "${TMPDIR:-/tmp}/OneCast-check-XXXXXX")"
    app="$scratch/Tests.app"
    flags+=(-D SELFTEST -Onone Tests/Check.swift)
else
    # A fresh bundle keeps old assets out of future builds.
    app="$(mktemp -d "$output/bundle-XXXXXX")/一竿.app"
    flags+=(-O -whole-module-optimization)
fi
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
if [[ "${1:-}" == "test" ]]; then
    plutil -replace CFBundleIdentifier -string local.onecast.offlinechecks "$app/Contents/Info.plist"
fi
cp Resources/* "$app/Contents/Resources/"
xcrun swiftc "${flags[@]}" Sources/*.swift -o "$app/Contents/MacOS/OneCast"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
if [[ "${1:-}" == "test" ]]; then
    run="$(mktemp -d "$output/run-XXXXXX")"
    "$app/Contents/MacOS/OneCast" --self-test "$run"
    test -e "$run/OK"
    echo "Tests passed. Snapshots in $run"
else
    if [[ -d "$output/一竿.app" ]]; then mv "$output/一竿.app" "$(dirname "$app")/previous.app"; fi
    mv "$app" "$output/一竿.app"
    du -sh "$output/一竿.app"
fi
