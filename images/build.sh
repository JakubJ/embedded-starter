#!/bin/bash
# Builds the shared images locally, under the same names CI publishes.
# Usage: ./build.sh [esp-idf|pico]
set -euo pipefail
cd "$(dirname "$0")"
. ../config.env
for p in ${1:-esp-idf pico}; do
  version=$(./version.sh "$p")
  npx --yes @devcontainers/cli build --workspace-folder "$p" --image-name "$REGISTRY/embedded-$p:$version"
done
