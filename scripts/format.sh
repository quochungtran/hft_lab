#!/usr/bin/env bash
# Format every tracked C++ file in place. Pass --check to only report differences.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=(-i)
[[ "${1:-}" == "--check" ]] && mode=(--dry-run --Werror)
git ls-files -co --exclude-standard '*.cpp' '*.hpp' '*.h' | xargs -r clang-format-18 "${mode[@]}"
