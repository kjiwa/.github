# Prints one annotation per line of $2 and returns 1; returns 0 when $2 is empty.
ci_report() {
  _ci_report_message="$1"
  _ci_report_matches="$2"
  if [ -z "$_ci_report_matches" ]; then
    return 0
  fi
  while IFS= read -r _ci_report_line; do
    printf '::error::%s: %s\n' "$_ci_report_message" "$_ci_report_line"
  done <<EOF
$_ci_report_matches
EOF
  return 1
}

# Annotates each tracked-file match of ERE $2 that ERE $3 does not exclude.
# Returns 1 on a finding and 2 when git grep or the filter fails; git grep
# exits 1 on no match.
ci_scan_paths() {
  _ci_scan_paths_message="$1"
  _ci_scan_paths_pattern="$2"
  _ci_scan_paths_exclude="$3"
  _ci_scan_paths_rc=0
  _ci_scan_paths_found=$(git grep -I -n -o -E "$_ci_scan_paths_pattern") || _ci_scan_paths_rc=$?
  if [ "$_ci_scan_paths_rc" -eq 1 ]; then
    return 0
  fi
  if [ "$_ci_scan_paths_rc" -ne 0 ]; then
    printf 'git grep failed (exit %s)\n' "$_ci_scan_paths_rc" >&2
    return 2
  fi
  _ci_scan_paths_rc=0
  _ci_scan_paths_kept=$(printf '%s\n' "$_ci_scan_paths_found" \
    | grep -v -E "$_ci_scan_paths_exclude") || _ci_scan_paths_rc=$?
  if [ "$_ci_scan_paths_rc" -gt 1 ]; then
    printf 'grep failed (exit %s)\n' "$_ci_scan_paths_rc" >&2
    return 2
  fi
  ci_report "$_ci_scan_paths_message" "$_ci_scan_paths_kept"
}

# Runs the tree and history scans of list $2 with the denylist.sh in directory
# $1. Both run; returns the higher status.
denylist_scan_all() {
  _denylist_scan_all_tree=0
  _denylist_scan_all_history=0
  sh "$1/denylist.sh" "$2" || _denylist_scan_all_tree=$?
  sh "$1/denylist.sh" --history "$2" || _denylist_scan_all_history=$?
  if [ "$_denylist_scan_all_tree" -gt "$_denylist_scan_all_history" ]; then
    return "$_denylist_scan_all_tree"
  fi
  return "$_denylist_scan_all_history"
}
