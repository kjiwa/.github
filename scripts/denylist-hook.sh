#!/bin/sh
# pre-push hook: scans the tree and history of the repository in the working
# directory for the strings in the file PRIVACY_DENYLIST_FILE names.
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
readonly SCRIPT_DIR

# shellcheck source=scripts/lib.sh
. "$SCRIPT_DIR/lib.sh"

die() {
  printf '%s\n' "$1" >&2
  exit 2
}

main() {
  _main_list="${PRIVACY_DENYLIST_FILE:-}"
  [ -n "$_main_list" ] || die 'PRIVACY_DENYLIST_FILE is not set'
  [ -f "$_main_list" ] && [ -r "$_main_list" ] ||
    die 'PRIVACY_DENYLIST_FILE is not a readable file'
  denylist_scan_all "$SCRIPT_DIR" "$_main_list"
}

main "$@"
