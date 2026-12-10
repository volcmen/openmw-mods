#!/usr/bin/env bash
# Print the CHANGELOG section of <mod> for <version> (Keep a Changelog format: "## [1.0.0] - 2026-12-10").
# usage: tools/changelog.sh <mod> <version>
set -euo pipefail
cd "$(dirname "$0")/.."
mod="$1"; ver="$2"
awk -v v="$ver" '
  /^## \[/ { if (on) exit; on = index($0, "[" v "]") > 0; next }
  on' "$mod/CHANGELOG.md"
