#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
readonly SCRIPT_DIR

# shellcheck source=scripts/lib.sh
. "$SCRIPT_DIR/lib.sh"

main() {
  _main_log=$(git log --format='%h %ae %ce' "$BASE_SHA..$HEAD_SHA")
  _main_matches=$(printf '%s\n' "$_main_log" \
    | awk '{ for (i = 2; i <= 3; i++) if ($i !~ /@users\.noreply\.github\.com$/ && $i != "noreply@github.com") { print; break } }')
  ci_report 'commit uses a non-noreply email' "$_main_matches"
}

main "$@"
