# ADR-0001: Single-Node k3s on EC2 (`t3.small`) for Kubernetes Orchestration

- **Status**: Accepted
- **Date**: 2026-12-10
- **Variant Requirement**: `k3s-1-node`

## Context

The personal project variant mandates a `k3s-1-node` Kubernetes cluster on AWS while keeping infrastructure within the AWS Free Plan ($0.00 target spend). Managed EKS ($73/month control plane alone) is out of budget and restricted by Free Plan SCPs.

## Decision

Provision a single Ubuntu 24.04 EC2 instance (`t3.small`, `dv-rassul-kadyrov-9463-k3s-1`) in `ap-southeast-2` inside VPC `10.227.0.0/16` via Terraform (`infra/terraform/compute.tf`), bootstrapped via `cloud-init` with k3s, Traefik Ingress, local-path storage, and metrics-server enabled.

## Consequences

- **Pros**: Zero control-plane fee, full Kubernetes API compatibility (Deployments, StatefulSets, HPA at 60% CPU, CronJobs at `43 5 * * *` UTC, DaemonSets, PodSecurity), and fast iteration.
- **Cons**: Single node is a single point of failure; `t3.small` (2 GiB RAM) requires tight container resource requests/limits and `k3s` swap/memory discipline.
