#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: verify_db_security.sh [--help]

Prove PostgreSQL least-privilege roles (app_ro cannot INSERT, app_rw cannot DROP)
and server-side password policy enforcement (min 12 chars + symbol required).

Environment variables:
  PGHOST           PostgreSQL host (required)
  PGPORT           PostgreSQL port (default: 5432)
  PGDATABASE       Database name (default: campus)
  DB_ADMIN_PW      admin role password
  DB_RW_PW         app_rw role password
  DB_RO_PW         app_ro role password
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

: "${PGHOST:?PGHOST must be set}"
PGPORT="${PGPORT:-5432}"
PGDATABASE="${PGDATABASE:-campus}"
: "${DB_ADMIN_PW:?DB_ADMIN_PW must be set}"
: "${DB_RW_PW:?DB_RW_PW must be set}"
: "${DB_RO_PW:?DB_RO_PW must be set}"

echo "1) Verifying app_ro can SELECT but CANNOT INSERT..."
PGPASSWORD="${DB_RO_PW}" psql -h "${PGHOST}" -p "${PGPORT}" -U app_ro -d "${PGDATABASE}" -c "SELECT count(*) FROM items;" >/dev/null
if PGPASSWORD="${DB_RO_PW}" psql -h "${PGHOST}" -p "${PGPORT}" -U app_ro -d "${PGDATABASE}" -c "INSERT INTO items(title, description) VALUES ('ro-hack','x');" 2>/dev/null; then
  echo "FAIL: app_ro was able to INSERT" >&2
  exit 1
fi
echo "PASS: app_ro INSERT rejected"

echo "2) Verifying app_rw can SELECT but CANNOT DROP TABLE..."
PGPASSWORD="${DB_RW_PW}" psql -h "${PGHOST}" -p "${PGPORT}" -U app_rw -d "${PGDATABASE}" -c "SELECT count(*) FROM items;" >/dev/null
if PGPASSWORD="${DB_RW_PW}" psql -h "${PGHOST}" -p "${PGPORT}" -U app_rw -d "${PGDATABASE}" -c "DROP TABLE items;" 2>/dev/null; then
  echo "FAIL: app_rw was able to DROP TABLE" >&2
  exit 1
fi
echo "PASS: app_rw DROP TABLE rejected"

echo "3) Verifying PostgreSQL enforce_password_policy() rejects weak passwords..."
for weak in "Short1!" "NoSymbol12345"; do
  if PGPASSWORD="${DB_ADMIN_PW}" psql -h "${PGHOST}" -p "${PGPORT}" -U admin -d "${PGDATABASE}" -c "SELECT public.enforce_password_policy('${weak}');" 2>/dev/null; then
    echo "FAIL: weak password '${weak}' accepted by DB policy" >&2
    exit 1
  fi
  echo "PASS: weak password rejected by PostgreSQL"
done

echo "All PostgreSQL least-privilege and password policy checks PASSED."
