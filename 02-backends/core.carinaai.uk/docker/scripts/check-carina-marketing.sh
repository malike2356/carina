#!/usr/bin/env bash
# Check the public marketing route through the dedicated Verlox Edge.

set -euo pipefail

EDGE_CONTAINER="${VERLOX_EDGE_CONTAINER:-verlox-edge-nginx}"
MARKETING_DIR="${VERLOX_EDGE_MARKETING_DIR:-/home/malike/apps/verlox-edge/www/marketing}"
AUTO_RELOAD="${VERLOX_EDGE_AUTO_RELOAD:-0}"
RELOADED_ONCE=0

check_once() {
  if [[ ! -s "${MARKETING_DIR}/index.html" ]]; then
    echo "ERROR: Missing ${MARKETING_DIR}/index.html." >&2
    return 1
  fi
  if ! docker exec "${EDGE_CONTAINER}" test -s /var/www/public_website/index.html; then
    echo "ERROR: Verlox Edge cannot read its marketing mount." >&2
    return 1
  fi
  local code
  code="$(curl -fsS -o /dev/null -w '%{http_code}' https://carinaai.uk/ || true)"
  if [[ "${code}" != "200" ]]; then
    echo "ERROR: https://carinaai.uk/ returned ${code:-no-response}." >&2
    return 1
  fi
  echo "OK: carinaai.uk returned 200 through Verlox Edge."
}

if check_once; then exit 0; fi
if [[ "${AUTO_RELOAD}" == "1" && "${RELOADED_ONCE}" == "0" ]]; then
  RELOADED_ONCE=1
  bash "$(dirname "${BASH_SOURCE[0]}")/reload-marketing-nginx.sh"
  check_once
fi
exit 1
