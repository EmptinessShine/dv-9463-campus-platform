#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: restore.sh (--latest | --key <s3-key> | --file <local-path>) --yes

Restore PostgreSQL from a gzipped SQL backup, verify checksum when available,
re-apply least-privilege grants, and verify row count.

Options:
  --latest          Download newest .sql.gz from s3://$BACKUP_BUCKET/$BACKUP_PREFIX/
  --key <s3-key>    Download specific S3 object key from $BACKUP_BUCKET
  --file <path>     Restore from a local .sql.gz file
  --yes             Required confirmation flag before overwriting database objects
  -h, --help        Show this help
EOF
}

MODE=""
TARGET=""
CONFIRMED="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --latest)
      MODE="latest"
      shift
      ;;
    --key)
      MODE="key"
      TARGET="${2:?--key requires a value}"
      shift 2
      ;;
    --file)
      MODE="file"
      TARGET="${2:?--file requires a value}"
      shift 2
      ;;
    --yes)
      CONFIRMED="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ -z "${MODE}" || "${CONFIRMED}" != "true" ]]; then
  echo "ERROR: specify one of --latest|--key|--file AND pass --yes" >&2
  usage >&2
  exit 1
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

for cmd in psql gunzip sha256sum; do
  command -v "${cmd}" >/dev/null 2>&1 || { echo "ERROR: required command not found: ${cmd}" >&2; exit 1; }
done

TMPDIR="$(mktemp -d)"
trap 'rm -rf "${TMPDIR}"' EXIT

if [[ "${MODE}" == "file" ]]; then
  [[ -r "${TARGET}" ]] || { echo "ERROR: backup file not found: ${TARGET}" >&2; exit 1; }
  LOCAL_DUMP="${TARGET}"
else
  command -v aws >/dev/null 2>&1 || { echo "ERROR: aws CLI required for S3 restore" >&2; exit 1; }
  if [[ "${MODE}" == "latest" ]]; then
    TARGET="$(aws s3api list-objects-v2 \
      --bucket "${BACKUP_BUCKET}" \
      --prefix "${BACKUP_PREFIX}/" \
      --region "${AWS_REGION}" \
      --query 'sort_by(Contents[?ends_with(Key, `.sql.gz`)], &LastModified)[-1].Key' \
      --output text)"
    if [[ -z "${TARGET}" || "${TARGET}" == "None" ]]; then
      echo "ERROR: no .sql.gz backups found in s3://${BACKUP_BUCKET}/${BACKUP_PREFIX}/" >&2
      exit 1
    fi
  fi
  DUMP_NAME="$(basename "${TARGET}")"
  LOCAL_DUMP="${TMPDIR}/${DUMP_NAME}"
  echo "[$(date -u +%FT%TZ)] Downloading s3://${BACKUP_BUCKET}/${TARGET}..."
  aws s3 cp "s3://${BACKUP_BUCKET}/${TARGET}" "${LOCAL_DUMP}" --region "${AWS_REGION}" --only-show-errors
  if aws s3 cp "s3://${BACKUP_BUCKET}/${TARGET}.sha256" "${LOCAL_DUMP}.sha256" --region "${AWS_REGION}" --only-show-errors 2>/dev/null; then
    (cd "${TMPDIR}" && sha256sum -c "${DUMP_NAME}.sha256")
  fi
fi

[[ -s "${LOCAL_DUMP}" ]] || { echo "ERROR: dump file is empty: ${LOCAL_DUMP}" >&2; exit 1; }

echo "[$(date -u +%FT%TZ)] Restoring ${LOCAL_DUMP} into ${PGDATABASE}@${PGHOST}:${PGPORT}..."
gunzip -c "${LOCAL_DUMP}" | psql -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" -d "${PGDATABASE}" --set ON_ERROR_STOP=1

psql -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" -d "${PGDATABASE}" --set ON_ERROR_STOP=1 <<'SQL'
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_rw;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_rw;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO app_ro;
SQL

COUNT="$(psql -h "${PGHOST}" -p "${PGPORT}" -U "${PGUSER}" -d "${PGDATABASE}" -tAc "SELECT count(*) FROM items;")"
echo "[$(date -u +%FT%TZ)] Restore complete. items count = ${COUNT}"
