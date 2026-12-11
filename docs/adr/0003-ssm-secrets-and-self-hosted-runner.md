# ADR-0003: AWS SSM Parameter Store & Self-Hosted GitHub Runner with EC2 IAM Role

- **Status**: Accepted
- **Date**: 2026-12-10

## Context

AWS Free Plan Service Control Policy (`p-igbm7jy4`) restricts workloads to `ap-southeast-2` and blocks `sts:AssumeRoleWithWebIdentity` (GitHub OIDC federation). At the same time, static AWS access keys in GitHub Secrets or container images are forbidden.

## Decision

1. Store all runtime secrets (`secret_key`, `db_admin_password`, `db_rw_password`, `db_ro_password`, `grafana_admin_password`) as KMS-encrypted `SecureString` parameters under `/dv-rassul-kadyrov-9463/*` in AWS SSM Parameter Store (Terraform creates placeholders with `ignore_changes = [value]`; actual values are populated out-of-band and synced into Kubernetes Secret `dv-rassul-kadyrov-9463-secrets` via `ops/sync-secrets.sh`).
2. Run CD, release, and rollback workflows (`cd.yml`, `release.yml`, `rollback.yml`) on a self-hosted GitHub Actions runner (`dv-rassul-kadyrov-9463-runner`) hosted on the k3s EC2 instance, authenticating to ECR, S3, SSM, and CloudWatch exclusively via the EC2 IAM Instance Profile (`dv-rassul-kadyrov-9463-node-role`).

## Consequences

- **Pros**: Zero long-lived AWS credentials anywhere in GitHub or Kubernetes manifests; OIDC SCP restriction bypassed cleanly without weakening IAM least privilege.
- **Cons**: CD depends on the self-hosted runner process being online on the EC2 node.
