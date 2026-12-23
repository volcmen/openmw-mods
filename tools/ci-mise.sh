#!/usr/bin/env bash
# Bootstrap the pinned Linux x64 toolchain on GitHub's Ubuntu runners.
set -euo pipefail

version=v2026.12.15
sha256=4c77424757584f22625ded67881298f1a7131da2284ad60aab6b765f24c96b2d
bin=$(mktemp -d "${RUNNER_TEMP:?}/mise-XXXXXXXX")
curl --fail --silent --show-error --location --retry 3 \
  "https://github.com/jdx/mise/releases/download/$version/mise-$version-linux-x64" -o "$bin/mise"
printf '%s  %s\n' "$sha256" "$bin/mise" | sha256sum --check
chmod +x "$bin/mise"
export PATH="$bin:$PATH"
mise trust mise.toml
mise install
echo "$bin" >> "${GITHUB_PATH:?}"
