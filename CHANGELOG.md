# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-11

### Added
- Sports Tournaments theme (`APP_NAME=Sports Tournaments`, `APP_OWNER=S23070505`) and `/api/tournaments` endpoint aliases.
- `PASSWORD_REQUIRE_SYMBOL` configuration flag and variant password policy enforcement (min length 12, symbol required).
- Blocking CI security gates in `.github/workflows/ci.yml`: `gitleaks`, `trivy` (image + IaC), `pip-audit`, and `password-policy`.
- Protected `main` branch and hardened `dv-rassul-kadyrov-9463` Kubernetes namespace.
- Linux operational scripts (`ops/backup.sh`, `ops/restore.sh`, `ops/healthcheck.sh`, `ops/sync-secrets.sh`, `ops/verify_db_security.sh`) with `set -euo pipefail`.
- PostgreSQL least-privilege roles (`admin`, `app_rw`, `app_ro`) with `scram-sha-256` and `enforce_password_policy()` in `app/sql/postgres_roles.sql`.
