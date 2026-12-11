# ADR-0004: Self-Hosted PostgreSQL Least-Privilege Roles & Automated S3 Backups

- **Status**: Accepted
- **Date**: 2026-12-10
- **Variant Requirements**: `postgresql`, `43 5 * * *` UTC cron, `7` days retention

## Context

The variant requires self-hosted PostgreSQL (`postgresql`, no ClickHouse), password policy enforcement (`min length 12`, `symbol required`), database network isolation, and daily automated backups at `43 5 * * *` UTC with 7-day retention.

## Decision

1. Run PostgreSQL 16 as a `StatefulSet` (`k8s/postgres-statefulset.yaml`) on `ClusterIP` only (never NodePort/LoadBalancer; port 5432 blocked in VPC SG and NACL).
2. Enforce `scram-sha-256` authentication and three distinct roles (`app/sql/postgres_roles.sql`): `admin` (schema/DDL owner), `app_rw` (DML only for app runtime), and `app_ro` (read-only for `postgres-exporter` & audits), plus `enforce_password_policy()` rejecting passwords shorter than 12 chars or lacking symbols.
3. Run `k8s/backup-cronjob.yaml` at `43 5 * * *` UTC (`pg_dump` → `gzip` → `sha256sum` → `s3://dv-rassul-kadyrov-9463-backups/postgres/`) with S3 lifecycle expiration set to 7 days (`infra/terraform/storage.tf`), paired with `ops/restore.sh` for checksum-verified recovery.

## Consequences

- **Pros**: Compromised app credentials (`app_rw`) cannot `DROP`/`ALTER` tables; backups are checksummed, off-node in S3, and auto-expired after 7 days.
- **Cons**: Restoring `--clean` dumps with superuser-owned helper procedures requires running `psql` as `postgres` and re-owning/granting `items` to `admin`/`app_rw`/`app_ro` (handled in our restore runbook).
