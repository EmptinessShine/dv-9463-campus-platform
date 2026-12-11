# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-11

### Added
- Full observability stack in `k8s/monitoring/`: Prometheus (`HighErrorRate5xx > 1%`, `HighLatencyP95 > 300ms`, `DatabaseDown`, `NodeHighCPU`), Grafana with provisioned RED/Node/PostgreSQL dashboard, `node-exporter`, and `postgres-exporter`.
- Centralized structured JSON log shipping via Fluent Bit DaemonSet (`k8s/logging/fluent-bit.yaml`) to AWS CloudWatch Logs (`/dv-rassul-kadyrov-9463/k3s/app`, 7-day retention).
- GitHub Actions CD, gated `prod` Release (`release.yml`), and instant `rollback.yml` workflows running on self-hosted runner with EC2 IAM Instance Profile.
- Architectural Decision Records (`docs/adr/0001`–`0004`) and production runbook documentation in `README.md`.

## [0.2.0] - 2026-12-11

### Added
- Terraform AWS infrastructure (`infra/terraform/`) for VPC `10.227.0.0/16`, `k3s-1-node` EC2 with `cloud-init`, ECR, S3 (files + 7-day backup lifecycle), SSM Parameter Store, CloudWatch Logs, and GitHub Actions OIDC.
- Hardened Kubernetes manifests (`k8s/`) for Sports Tournaments app (2 replicas, probes, limits, Traefik Ingress), HPA (`60%` CPU), PostgreSQL 17.6 StatefulSet + PVC, and S3 backup CronJob (`43 5 * * *` UTC).

## [0.1.0] - 2026-12-11

### Added
- Sports Tournaments theme (`APP_NAME=Sports Tournaments`, `APP_OWNER=S23070505`) and `/api/tournaments` endpoint aliases.
- `PASSWORD_REQUIRE_SYMBOL` configuration flag and variant password policy enforcement (min length 12, symbol required).
- Blocking CI security gates in `.github/workflows/ci.yml`: `gitleaks`, `trivy` (image + IaC), `pip-audit`, and `password-policy`.
- Protected `main` branch and hardened `dv-rassul-kadyrov-9463` Kubernetes namespace.
- Linux operational scripts (`ops/backup.sh`, `ops/restore.sh`, `ops/healthcheck.sh`, `ops/sync-secrets.sh`, `ops/verify_db_security.sh`) with `set -euo pipefail`.
- PostgreSQL least-privilege roles (`admin`, `app_rw`, `app_ro`) with `scram-sha-256` and `enforce_password_policy()` in `app/sql/postgres_roles.sql`.
