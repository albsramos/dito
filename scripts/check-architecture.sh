#!/bin/bash
# The rules in docs/architecture.md that a script can check.
set -euo pipefail
cd "$(dirname "$0")/../Sources/DitoKit"
failed=0
fail() { echo "error: $1"; failed=1; }

if grep -rlE '^(@preconcurrency )?import (AppKit|SwiftUI|FluidAudio|AVFoundation)' Domain; then
  fail "Domain can't import frameworks"
fi
if grep -rl --exclude-dir=Services '^import FluidAudio' .; then fail "only Services can import FluidAudio"; fi
if grep -rl '^import SwiftUI' Services; then fail "Services can't import SwiftUI"; fi
if grep -l '^import \(SwiftUI\|AppKit\)' Features/*/*Store.swift; then fail "stores can't import a UI framework"; fi
while read -r lines file; do
  if [ "$file" != total ] && [ "$lines" -gt 250 ]; then fail "$file has $lines lines, the limit is 250"; fi
done < <(find . -name '*.swift' -exec wc -l {} +)

if [ "$failed" = 0 ]; then echo "Architecture OK"; fi
exit "$failed"
