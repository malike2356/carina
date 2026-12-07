#!/usr/bin/env bash
# Behavioral checks for the npm token patterns added after a committed
# .npmrc.publish token was missed (scripts/scan-secrets.sh).
#
# Tokens are built at runtime so this file stays scannable.
#   bash scripts/scan-secrets.test.sh

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCAN="${ROOT}/scripts/scan-secrets.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

failures=0

repeat() {
  local char="$1"
  local count="$2"
  local i
  for ((i = 0; i < count; i++)); do
    printf '%s' "$char"
  done
}

scan() {
  set +e
  SCAN_OUT="$("$SCAN" "$@" 2>&1)"
  SCAN_CODE=$?
  set -e
}

pass() {
  echo "ok    $1"
}

fail() {
  echo "FAIL  $1" >&2
  failures=$((failures + 1))
}

expect_label() {
  local name="$1"
  local file="$2"
  local label="$3"
  scan "$file"
  if [[ "$SCAN_CODE" -eq 0 ]]; then
    fail "$name: expected a block, got clean"
    return
  fi
  if ! printf '%s\n' "$SCAN_OUT" | grep -F "$label" >/dev/null; then
    fail "$name: missing label [$label]"
    return
  fi
  pass "$name"
}

expect_clean() {
  local name="$1"
  local file="$2"
  scan "$file"
  if [[ "$SCAN_CODE" -ne 0 ]]; then
    fail "$name: expected clean, exit $SCAN_CODE"
    printf '%s\n' "$SCAN_OUT" >&2
    return
  fi
  if ! printf '%s\n' "$SCAN_OUT" | grep -F "Clean: no secrets detected." >/dev/null; then
    fail "$name: missing clean marker"
    return
  fi
  pass "$name"
}

NPM30="npm_$(repeat a 30)"
NPM29="npm_$(repeat a 29)"
NPM36="npm_$(repeat c 36)"
AUTH20="$(repeat b 20)"
AUTH19="$(repeat b 19)"
# Hyphen stops the npm_* class. The .npmrc assignment pattern still matches.
HYPHENATED="npm_abcd-$(repeat d 20)"

printf 'const token = "%s";\n' "$NPM30" > "$TMP/npm-token.js"
printf 'const token = "%s";\n' "$NPM29" > "$TMP/npm-short.js"
printf '//registry.npmjs.org/:_authToken=%s\n' "$NPM36" > "$TMP/npmrc-publish"
printf '//registry.npmjs.org/:_authToken=%s\n' "$HYPHENATED" > "$TMP/npmrc-hyphen"
printf '//registry.npmjs.org/:_authToken=%s\n' "$AUTH20" > "$TMP/auth-exact"
printf '//registry.npmjs.org/:_authToken=%s\n' "$AUTH19" > "$TMP/auth-short"
printf '//registry.npmjs.org/:_authToken=${NPM_TOKEN}\n' > "$TMP/auth-env"
printf 'npm access tokens belong in the user npmrc, not in git.\n' > "$TMP/docs.txt"

expect_label "npm token at the 30-character boundary" "$TMP/npm-token.js" "npm access token"
expect_clean "npm token one character under the boundary" "$TMP/npm-short.js"
expect_label "filled .npmrc.publish line" "$TMP/npmrc-publish" "npm access token"
expect_label "filled .npmrc.publish line (auth assignment)" "$TMP/npmrc-publish" ".npmrc-style auth token assignment"
expect_label "hyphenated .npmrc token" "$TMP/npmrc-hyphen" ".npmrc-style auth token assignment"
expect_label "_authToken at the 20-character boundary" "$TMP/auth-exact" ".npmrc-style auth token assignment"
expect_clean "_authToken one character under the boundary" "$TMP/auth-short"
expect_clean "publisher env interpolation" "$TMP/auth-env"
expect_clean "prose mention of npm tokens" "$TMP/docs.txt"
expect_clean "publisher script has no literal token" "${ROOT}/scripts/publish-carina-agent.sh"
expect_clean "this test does not embed a literal token" "$0"

if [[ "$failures" -ne 0 ]]; then
  echo "$failures check(s) failed." >&2
  exit 1
fi

echo "scan-secrets npm patterns: all checks passed."
