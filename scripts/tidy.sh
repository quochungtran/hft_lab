#!/usr/bin/env bash
# Run clang-tidy on our own sources (not on third-party code under _deps).
# Usage: scripts/tidy.sh [extra run-clang-tidy args, e.g. -fix]
set -euo pipefail
cd "$(dirname "$0")/.."
cmake --preset clang-debug >/dev/null
# Generated headers and third-party libraries must exist before analysis.
cmake --build --preset clang-debug >/dev/null
run-clang-tidy-18 -quiet -p build/clang-debug "$@" '^(?!.*/(_deps|build)/).*$'
