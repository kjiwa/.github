#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
readonly SCRIPT_DIR
readonly ALLOWED=':/(Users|home)/(user|runner)/'

# shellcheck source=scripts/lib.sh
. "$SCRIPT_DIR/lib.sh"

main() {
  _main_pattern='(~|\$\{?HOME\}?|/(Users|home)/[^/[:space:]]+)/[^[:space:]"]*'"$OWNER"'|com\.'"$OWNER"'\.'
  ci_scan_paths 'owner-specific path or identifier found' "$_main_pattern" "$ALLOWED"
}

main "$@"
