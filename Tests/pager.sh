#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
swiftc Tests/Fixture.swift -o build/TestExtra
receipt=$(mktemp)
build/TestExtra "$receipt" &
fixture=$!
trap 'kill "$fixture" 2>/dev/null || true' EXIT
MF_FIXTURE=$fixture ./build.sh test
if [[ ! -s "$receipt" ]]; then
    echo "Test icon did not receive AXPress. Check Accessibility access for the test runner." >&2
    exit 1
fi
cat "$receipt"
echo
