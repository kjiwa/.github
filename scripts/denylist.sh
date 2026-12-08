#!/bin/sh
# Usage: denylist.sh [--history [--all]] <list> [<pathspec>...]
# --all scans every ref, its name and tag message, and every commit message
# whatever the pathspecs.
# <list> holds one fixed string per line; blank and "#" lines are ignored.
# Exits 0 when clean, 1 on hits, 2 on error. Matched text is never printed.
set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
readonly SCRIPT_DIR
# Stripped from a line before matching, so the owner's public GitHub path is not a hit.
readonly OWNER_REF='kjiwa/'

die() {
  printf 'denylist: %s\n' "$1" >&2
  exit 2
}

write_patterns() {
  [ -r "$2" ] || die "cannot read list: $2"
  _write_patterns_status=0
  sed 's/[[:space:]]*$//' "$2" |
    grep -v '^[[:space:]]*\(#.*\)\{0,1\}$' >"$1/patterns" ||
    _write_patterns_status=$?
  [ "$_write_patterns_status" -eq 0 ] || die "no patterns in list: $2"
}

# Reads "<path>:<line>:<text>" (tree) or "\001<hash>"-delimited log (history).
report() {
  awk -f "$SCRIPT_DIR/denylist.awk" -v history="$2" -v ref="$OWNER_REF" -v list="$1/patterns" "$3"
}

require_tracked() {
  [ "$#" -eq 0 ] || git ls-files --error-unmatch -- "$@" >/dev/null 2>&1 ||
    die 'a pathspec matches no tracked file, or not a git repository'
}

# A listed string in a file name is reported as line 0.
scan_tree() {
  _scan_tree_work="$1"
  shift
  _scan_tree_status=0
  git -c core.quotePath=false grep --no-color -n -a -i -F \
    -f "$_scan_tree_work/patterns" -- "$@" >"$_scan_tree_work/matches" ||
    _scan_tree_status=$?
  [ "$_scan_tree_status" -le 1 ] || die 'git grep failed'
  git -c core.quotePath=false ls-files -- "$@" >"$_scan_tree_work/names" ||
    die 'git ls-files failed'
  awk '{ print $0 ":0:" $0 }' "$_scan_tree_work/names" >>"$_scan_tree_work/matches"
  report "$_scan_tree_work" 0 "$_scan_tree_work/matches"
}

# Each ref is reported by the hash it points to: its name may hold a listed string.
append_refs() {
  git --no-replace-objects for-each-ref \
    --format='%01%(objectname)%0a%(refname)%0a%(contents)' >>"$1" ||
    die 'git for-each-ref failed'
}

# Author fields are left out: only messages and diffs are scanned.
scan_history() {
  _scan_history_work="$1"
  _scan_history_all="$2"
  shift 2
  if [ "$_scan_history_all" -eq 1 ]; then
    set -- --all --full-history --sparse -- "$@"
  else
    set -- -- "$@"
  fi
  git --no-replace-objects -c core.quotePath=false log -p -m --no-color \
    --no-ext-diff --no-textconv --text \
    --format='%x01%H%n%B' "$@" >"$_scan_history_work/log" || die 'git log failed'
  [ "$_scan_history_all" -eq 0 ] || append_refs "$_scan_history_work/log"
  report "$_scan_history_work" 1 "$_scan_history_work/log"
}

main() {
  _main_history=0
  _main_all=0
  if [ "${1:-}" = '--history' ]; then
    _main_history=1
    shift
    if [ "${1:-}" = '--all' ]; then
      _main_all=1
      shift
    fi
  fi
  [ "${1:-}" != '--all' ] && [ "$#" -ge 1 ] ||
    die 'usage: denylist.sh [--history [--all]] <list> [<pathspec>...]'

  _main_work=$(mktemp -d "${TMPDIR:-/tmp}/denylist.XXXXXX") || die 'mktemp failed'
  readonly _main_work
  trap 'rm -rf "$_main_work"' EXIT
  trap 'exit 2' HUP INT TERM
  export LC_ALL=C
  write_patterns "$_main_work" "$1"
  shift
  require_tracked "$@"

  _main_status=0
  # awk exits 2 on its own failures, which passes through as an error.
  if [ "$_main_history" -eq 1 ]; then
    scan_history "$_main_work" "$_main_all" "$@" || _main_status=$?
  else
    scan_tree "$_main_work" "$@" || _main_status=$?
  fi
  exit "$_main_status"
}

main "$@"
