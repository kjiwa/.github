#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
readonly SCRIPT_DIR

# shellcheck source=scripts/lib.sh
. "$SCRIPT_DIR/lib.sh"

main() {
  if [ -z "${PRIVACY_DENYLIST:-}" ]; then
    printf 'PRIVACY_DENYLIST secret is empty\n' >&2
    exit 1
  fi
  umask 077
  _main_list=$(mktemp "${TMPDIR:-/tmp}/denylist-list.XXXXXX")
  readonly _main_list
  trap 'rm -f "$_main_list"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  printf '%s\n' "$PRIVACY_DENYLIST" >"$_main_list"

  denylist_scan_all "$SCRIPT_DIR" "$_main_list"
}

main "$@"
