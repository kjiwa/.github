#!/bin/sh
set -eu

main() {
  cd "$RUNNER_TEMP"
  _main_base="https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}"
  _main_tarball="gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz"
  curl -fsSLO --connect-timeout 10 --max-time 120 "${_main_base}/${_main_tarball}"
  curl -fsSLO --connect-timeout 10 --max-time 120 "${_main_base}/gitleaks_${GITLEAKS_VERSION}_checksums.txt"
  grep " ${_main_tarball}\$" "gitleaks_${GITLEAKS_VERSION}_checksums.txt" | sha256sum -c -
  tar -xz -C /usr/local/bin -f "${_main_tarball}" gitleaks
  cd "$GITHUB_WORKSPACE"
  gitleaks git . --redact --no-banner -v
}

main "$@"
