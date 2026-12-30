#!/bin/sh
# Paths in the frozen input lists are relative to this folder.
set -eu
export LC_ALL=C
cd "$(dirname "$0")"
for file in FROZEN.sha256 cube/FROZEN.sha256 cube/BLEND.sha256 paths/FROZEN.sha256 paths/CONTROL.sha256 paths/dye/FROZEN.sha256 waves/FROZEN.sha256 waves/CLOCK.sha256 waves/SAMPLING.sha256 REFINEMENT.sha256 steps/FROZEN.sha256; do
    if command -v sha256sum >/dev/null; then
        sha256sum -c "$file"
    else
        shasum -a 256 -c "$file"
    fi
done
