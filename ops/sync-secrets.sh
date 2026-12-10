#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: sync-secrets.sh [--restart] [--help]

Fetch application and database secrets from AWS SSM Parameter Store (SecureString)
using the node IAM instance role and apply them to Kubernetes Secret
dv-rassul-kadyrov-9463-secrets without printing secret values.

Options:
  --restart   Rollout-restart the app Deployment after updating the Secret
  -h, --help  Show this help
EOF
}

RESTART="false"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --restart)
      RESTART="true"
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

RESOURCE_PREFIX="${RESOURCE_PREFIX:-dv-rassul-kadyrov-9463}"
NAMESPACE="${NAMESPACE:-dv-rassul-kadyrov-9463}"
SECRET_NAME="${SECRET_NAME:-dv-rassul-kadyrov-9463-secrets}"
AWS_REGION="${AWS_REGION:-ap-southeast-2}"

for cmd in aws kubectl; do
  command -v "${cmd}" >/dev/null 2>&1 || { echo "ERROR: required command not found: ${cmd}" >&2; exit 1; }
done

get_ssm() {
  local param="/${RESOURCE_PREFIX}/$1"
  aws ssm get-parameter \
    --name "${param}" \
    --with-decryption \
    --region "${AWS_REGION}" \
    --query 'Parameter.Value' \
    --output text
}

SECRET_KEY="$(get_ssm secret_key)"
DB_ADMIN_PASSWORD="$(get_ssm db_admin_password)"
DB_RW_PASSWORD="$(get_ssm db_rw_password)"
DB_RO_PASSWORD="$(get_ssm db_ro_password)"
GRAFANA_ADMIN_PASSWORD="$(get_ssm grafana_admin_password)"

kubectl -n "${NAMESPACE}" create secret generic "${SECRET_NAME}" \
  --from-literal=SECRET_KEY="${SECRET_KEY}" \
  --from-literal=DB_ADMIN_PASSWORD="${DB_ADMIN_PASSWORD}" \
  --from-literal=DB_PASSWORD="${DB_RW_PASSWORD}" \
  --from-literal=DB_RO_PASSWORD="${DB_RO_PASSWORD}" \
  --from-literal=GRAFANA_ADMIN_PASSWORD="${GRAFANA_ADMIN_PASSWORD}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Synced SSM parameters from /${RESOURCE_PREFIX}/* into ${NAMESPACE}/${SECRET_NAME}"

if [[ "${RESTART}" == "true" ]]; then
  kubectl -n "${NAMESPACE}" rollout restart "deploy/${RESOURCE_PREFIX}-app"
  kubectl -n "${NAMESPACE}" rollout status "deploy/${RESOURCE_PREFIX}-app" --timeout=120s
fi
