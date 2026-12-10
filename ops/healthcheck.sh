#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: healthcheck.sh [BASE_URL]

Verify Sports Tournaments service health, readiness, metadata, and Prometheus metrics.

Arguments / Environment:
  BASE_URL   Service base URL (default: $BASE_URL or http://127.0.0.1:8000)
  TIMEOUT    Curl max-time in seconds (default: 5)
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

BASE_URL="${1:-${BASE_URL:-http://127.0.0.1:8000}}"
BASE_URL="${BASE_URL%/}"
TIMEOUT="${TIMEOUT:-5}"

command -v curl >/dev/null 2>&1 || { echo "ERROR: curl is required" >&2; exit 1; }

FAILURES=0

check_endpoint() {
  local path="$1"
  local expected="$2"
  local body
  local code
  body="$(curl -sS --max-time "${TIMEOUT}" -w '\n%{http_code}' "${BASE_URL}${path}" || true)"
  code="$(printf '%s\n' "${body}" | tail -n1)"
  body="$(printf '%s\n' "${body}" | sed '$d')"

  if [[ "${code}" == "200" && "${body}" == *"${expected}"* ]]; then
    echo "PASS ${path} (HTTP ${code})"
  else
    echo "FAIL ${path} (HTTP ${code:-000}): expected '${expected}'" >&2
    FAILURES=$((FAILURES + 1))
  fi
}

check_endpoint "/healthz" '"status":"ok"'
check_endpoint "/readyz" '"ready":true'
check_endpoint "/info" '"db_engine"'
check_endpoint "/metrics" 'db_up 1.0'

if [[ "${FAILURES}" -gt 0 ]]; then
  echo "Healthcheck FAILED (${FAILURES} check(s))" >&2
  exit 1
fi

echo "All healthchecks PASSED for ${BASE_URL}"
