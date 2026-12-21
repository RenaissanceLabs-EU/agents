#!/bin/bash
# Pass an existing development app to exercise launch and outage handling offline.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
exe="$work/StudioChecks"
args=()
if [[ $# -gt 0 ]]; then
  ditto "$1" "$work/Test.app"
  exe="$work/Test.app/Contents/MacOS/Studio"
  plutil -replace CFBundleIdentifier -string "eu.renaissancelabs.test.$RANDOM" "$work/Test.app/Contents/Info.plist"
  args+=(--integration)
fi
xcrun swiftc -D STUDIO_TEST -parse-as-library -target arm64-apple-macosx14.0 -module-cache-path "$work/cache" mac/*.swift tests/StudioChecks.swift -o "$exe"
if [[ $# -gt 0 ]]; then codesign --force -s - "$work/Test.app"; fi
RL_MEMORY_DIR="$work/memory" "$exe" "${args[@]-}"
