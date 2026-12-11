# ADR-0002: Cloud Logging via Fluent Bit DaemonSet to AWS CloudWatch Logs

- **Status**: Accepted
- **Date**: 2026-12-10
- **Variant Requirement**: `cloud-logging-fluentbit`

## Context

The personal variant specifies `cloud-logging-fluentbit` for centralized structured JSON log collection. Application pods write JSON logs (`ts`, `level`, `logger`, `msg`, `request_id`, `method`, `path`, `status`, `duration_ms`) to stdout/stderr.

## Decision

Deploy `aws-for-fluent-bit:2.32.4` as a Kubernetes DaemonSet (`k8s/logging/fluent-bit.yaml`) tailing `/var/log/containers/dv-rassul-kadyrov-9463-app*.log` with `cri` + `json_log` parsers and streaming to CloudWatch Logs group `/dv-rassul-kadyrov-9463/k3s/app` (7-day retention, Terraform-managed in `infra/terraform/logs_iam.tf`). Namespace PodSecurity uses `enforce: privileged` with `audit: restricted` and `warn: restricted` so Fluent Bit and `node-exporter` can mount read-only host log/proc paths while app workloads remain `restricted`.

## Consequences

- **Pros**: Centralized, searchable log retention in AWS CloudWatch without running Elasticsearch/Loki inside the 2 GiB node; authenticates via EC2 IAM Instance Profile with zero static keys.
- **Cons**: Requires `hostPath` read-only mounts for `/var/log/containers` and `/var/log/pods`.
