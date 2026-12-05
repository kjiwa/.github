#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
readonly SCRIPT_DIR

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

  _main_tree=0
  _main_history=0
  sh "$SCRIPT_DIR/denylist.sh" "$_main_list" || _main_tree=$?
  sh "$SCRIPT_DIR/denylist.sh" --history "$_main_list" || _main_history=$?
  if [ "$_main_tree" -gt "$_main_history" ]; then
    exit "$_main_tree"
  fi
  exit "$_main_history"
}

main "$@"
