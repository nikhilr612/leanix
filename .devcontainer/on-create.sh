#!/usr/bin/env bash
# Runs once when the container is created (and during Codespaces prebuilds):
# fetch the prebuilt Mathlib cache and build the project.
set -euo pipefail
cd "$(dirname "$0")/.."

# Make sure the project's toolchain is installed (it is preinstalled in the
# image when lean-toolchain matches LEAN_VERSION).
lean --version

# `lake exe cache get` is the usual failure point (network, rate limits):
# retry a few times before giving up.
for attempt in 1 2 3 4; do
  if lake exe cache get; then
    break
  fi
  if [[ $attempt == 4 ]]; then
    echo "lake exe cache get failed 4 times; run it again by hand." >&2
    exit 1
  fi
  echo "cache get failed (attempt $attempt), retrying in $((attempt * 10))s..." >&2
  sleep $((attempt * 10))
done

lake build
