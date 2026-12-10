#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: backup.sh [--help]

Dump the self-hosted PostgreSQL database, compress with gzip, compute SHA-256,
and upload both artifacts to Amazon S3.

Environment variables:
  PGHOST           PostgreSQL host (required)
  PGPORT           PostgreSQL port (default: 5432)
  PGDATABASE       Database name (default: campus)
  PGUSER           Database user (default: admin)
  PGPASSWORD       Database password (or set PGPASSWORD_FILE)
  PGPASSWORD_FILE  Path to file containing database password
  BACKUP_BUCKET    S3 bucket name (default: dv-rassul-kadyrov-9463-backups)
  BACKUP_PREFIX    S3 key prefix (default: postgres)
  AWS_REGION       AWS region (default: ap-southeast-2)
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

: "${PGHOST:?PGHOST must be set}"
PGPORT="${PGPORT:-5432}"
PGDATABASE="${PGDATABASE:-campus}"
PGUSER="${PGUSER:-admin}"
BACKUP_BUCKET="${BACKUP_BUCKET:-dv-rassul-kadyrov-9463-backups}"
BACKUP_PREFIX="${BACKUP_PREFIX:-postgres}"
AWS_REGION="${AWS_REGION:-ap-southeast-2}"

if [[ -n "${PGPASSWORD_FILE:-}" ]]; then
  [[ -r "${PGPASSWORD_FILE}" ]] || { echo "ERROR: PGPASSWORD_FILE not readable: ${PGPASSWORD_FILE}" >&2; exit 1; }
  PGPASSWORD="$(tr -d '\r\n' < "${PGPASSWORD_FILE}")"
fi
export PGPASSWORD="${PGPASSWORD:?PGPASSWORD or PGPASSWORD_FILE must be set}"

for cmd in pg_dump gzip sha256sum aws; do
  command -v "${cmd}" >/dev/null 2>&1 || { echo "ERROR: required command not found: ${cmd}" >&2; exit 1; }
done

TMPDIR="$(mktemp -d)"
trap 'rm -rf "${TMPDIR}"' EXIT

TS="$(date -u +%Y%m%dT%H%M%SZ)"
DUMP_NAME="dv-rassul-kadyrov-9463-${TS}.sql.gz"
DUMP_PATH="${TMPDIR}/${DUMP_NAME}"
SHA_PATH="${DUMP_PATH}.sha256"

echo "[$(date -u +%FT%TZ)] Dumping ${PGDATABASE}@${PGHOST}:${PGPORT} as ${PGUSER}..."
pg_dump -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" -d "${PGDATABASE}" \
  --no-owner --no-acl --clean --if-exists | gzip -9 > "${DUMP_PATH}"

if [[ ! -s "${DUMP_PATH}" ]]; then
  echo "ERROR: dump file is empty: ${DUMP_PATH}" >&2
  exit 1
fi

(cd "${TMPDIR}" && sha256sum "${DUMP_NAME}" > "${DUMP_NAME}.sha256")
SIZE_BYTES="$(wc -c < "${DUMP_PATH}")"
S3_URI="s3://${BACKUP_BUCKET}/${BACKUP_PREFIX}/${DUMP_NAME}"

echo "[$(date -u +%FT%TZ)] Uploading ${DUMP_NAME} (${SIZE_BYTES} bytes) to ${S3_URI}..."
aws s3 cp "${DUMP_PATH}" "${S3_URI}" --sse AES256 --region "${AWS_REGION}" --only-show-errors
aws s3 cp "${SHA_PATH}" "${S3_URI}.sha256" --sse AES256 --region "${AWS_REGION}" --only-show-errors

echo "[$(date -u +%FT%TZ)] Backup complete: ${S3_URI} (${SIZE_BYTES} bytes)"
