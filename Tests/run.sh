#!/bin/bash
# Checks the parts of ClipMate that don't need the app running. Needs only swiftc.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
swiftc -parse-as-library ClipMate/Models/TextTransform.swift Tests/TextTransformTests.swift -o "$OUT/tests"
"$OUT/tests"
