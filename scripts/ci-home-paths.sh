#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
readonly SCRIPT_DIR
readonly PATTERN='(/(Users|home)/|[A-Za-z]:\\Users\\)[A-Za-z0-9_.-]+'
readonly ALLOWED='/(Users|home)/(user|runner)$'

# shellcheck source=scripts/lib.sh
. "$SCRIPT_DIR/lib.sh"

main() {
  ci_scan_paths 'machine-local path found' "$PATTERN" "$ALLOWED"
}

main "$@"
