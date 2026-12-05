# Sourced by the ci-*.sh scripts; no set -eu and no main by design.

# Prints one annotation per line of $2 and returns 1; returns 0 when $2 is empty.
ci_report() {
  ci_report_message="$1"
  ci_report_matches="$2"
  if [ -z "$ci_report_matches" ]; then
    return 0
  fi
  while IFS= read -r ci_report_line; do
    printf '::error::%s: %s\n' "$ci_report_message" "$ci_report_line"
  done <<EOF2
$ci_report_matches
EOF2
  return 1
}

# Annotates each tracked-file match of ERE $2 that ERE $3 does not exclude.
# Returns 1 on a finding and 2 when git grep or the filter fails; git grep
# exits 1 on no match.
ci_scan_paths() {
  ci_scan_paths_message="$1"
  ci_scan_paths_pattern="$2"
  ci_scan_paths_exclude="$3"
  ci_scan_paths_rc=0
  ci_scan_paths_found=$(git grep -I -n -o -E "$ci_scan_paths_pattern") || ci_scan_paths_rc=$?
  if [ "$ci_scan_paths_rc" -eq 1 ]; then
    return 0
  fi
  if [ "$ci_scan_paths_rc" -ne 0 ]; then
    printf 'git grep failed (exit %s)\n' "$ci_scan_paths_rc" >&2
    return 2
  fi
  ci_scan_paths_rc=0
  ci_scan_paths_kept=$(printf '%s\n' "$ci_scan_paths_found" \
    | grep -v -E "$ci_scan_paths_exclude") || ci_scan_paths_rc=$?
  if [ "$ci_scan_paths_rc" -gt 1 ]; then
    printf 'grep failed (exit %s)\n' "$ci_scan_paths_rc" >&2
    return 2
  fi
  ci_report "$ci_scan_paths_message" "$ci_scan_paths_kept"
}
