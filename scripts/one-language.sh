#!/bin/sh
set -eu

readonly PROGRAM="${0##*/}"
readonly WORKFLOW_PATTERN='^[[:space:]]*(-[[:space:]]+)?run:[[:space:]]*[|>]'
readonly WORKFLOW_RULE='multi-line run block belongs in a script'
# A program is open when, after jq or awk, the complete "..." and '...' spans are
# followed by a ' that the line never closes.
readonly SHELL_PATTERN="^[[:space:]]*(([^#[:space:]].*)?[^[:alnum:]_.#-])?(jq|awk)[[:space:]]([^'\"]|\"([^\"\\\\]|\\\\.)*\"|'[^']*')*'[^']*\$"
readonly SHELL_RULE='multi-line program belongs in its own file (jq, awk)'

_usage() {
  printf 'usage: %s [<dir>]\n' "$PROGRAM" >&2
}

# Prints "path:line: rule" per hit; returns 1 on hits, 2 on a failed read.
_scan() {
  _scan_dir="$1"
  _scan_pattern="$2"
  _scan_rule="$3"
  shift 3
  _scan_rc=0
  _scan_out=$(git -C "$_scan_dir" grep -n -E -e "$_scan_pattern" -- "$@") || _scan_rc=$?
  if [ "$_scan_rc" -eq 1 ]; then
    return 0
  fi
  if [ "$_scan_rc" -ne 0 ]; then
    printf '%s: git grep failed in %s (exit %s)\n' "$PROGRAM" "$_scan_dir" "$_scan_rc" >&2
    return 2
  fi
  printf '%s\n' "$_scan_out" | sed "s/^\([^:]*:[0-9]*\):.*/\1: $_scan_rule/"
  return 1
}

main() {
  if [ "$#" -gt 1 ]; then
    _usage
    exit 2
  fi
  _main_dir="${1:-.}"
  _main_status=0

  _main_rc=0
  _scan "$_main_dir" "$WORKFLOW_PATTERN" "$WORKFLOW_RULE" \
    '.github/workflows/*.yml' '.github/workflows/*.yaml' \
    ':(glob)**/action.yml' ':(glob)**/action.yaml' || _main_rc=$?
  if [ "$_main_rc" -eq 2 ]; then
    exit 2
  fi
  if [ "$_main_rc" -eq 1 ]; then
    _main_status=1
  fi

  _main_rc=0
  _scan "$_main_dir" "$SHELL_PATTERN" "$SHELL_RULE" '*.sh' || _main_rc=$?
  if [ "$_main_rc" -eq 2 ]; then
    exit 2
  fi
  if [ "$_main_rc" -eq 1 ]; then
    _main_status=1
  fi

  exit "$_main_status"
}

main "$@"
