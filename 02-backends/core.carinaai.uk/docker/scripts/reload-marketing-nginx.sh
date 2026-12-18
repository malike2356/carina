#!/usr/bin/env bash
# Validate and reload the shared Verlox Edge after a marketing content update.

set -euo pipefail

EDGE_CONTAINER="${VERLOX_EDGE_CONTAINER:-verlox-edge-nginx}"
MARKETING_DIR="${VERLOX_EDGE_MARKETING_DIR:-/home/malike/apps/verlox-edge/www/marketing}"

if [[ ! -s "${MARKETING_DIR}/index.html" ]]; then
  echo "ERROR: ${MARKETING_DIR}/index.html is missing or empty." >&2
  exit 1
fi

docker exec "${EDGE_CONTAINER}" nginx -t
docker exec "${EDGE_CONTAINER}" nginx -s reload
docker exec "${EDGE_CONTAINER}" test -s /var/www/public_website/index.html

echo "OK: Verlox Edge serves the marketing files."
echo "Verify: curl -fsS -o /dev/null -w '%{http_code}\\n' https://carinaai.uk/"
