# Sports Tournaments Platform (`dv-9463-campus-platform`)

> **CSS4003 DevOps 2 — Final Project (Narxoz University)**  
> Owner: `S23070505` · Cloud Track: **AWS Free Plan** (`ap-southeast-2`) · Release: `v1.0.0`

Production-shaped **Sports Tournaments** service deployed on AWS with Terraform, single-node `k3s`, self-hosted PostgreSQL, S3 object storage & backups, AWS SSM secrets, Fluent Bit → CloudWatch Logs, Prometheus + Grafana observability, and automated CI/CD with gated production releases and rollback.

## Personal Variant Summary

| Parameter | Variant Value |
|---|---|
| Theme (`APP_NAME` / items) | `Sports tournaments` (`Sports Tournaments`, `/api/tournaments`) |
| Resource name prefix | `dv-rassul-kadyrov-9463` |
| VPC / network CIDR | `10.227.0.0/16` (public `10.227.1.0/24`, private `10.227.2.0/24`) |
| Database engine (self-hosted) | `postgresql` (no ClickHouse) |
| Kubernetes cluster | `k3s-1-node` (`t3.small`, Ubuntu 24.04) |
| Logging stack | `cloud-logging-fluentbit` → `/dv-rassul-kadyrov-9463/k3s/app` |
| Password policy | Min length `12`, symbol required (`yes`) |
| HPA CPU target | `60%` (2–5 replicas) |
| Alert thresholds | 5xx error rate `> 1%`, p95 latency `> 300ms` |
| Backup schedule & retention | `43 5 * * *` (UTC), `7` days S3 lifecycle |

## Architecture

```mermaid
flowchart LR
    User["Users / Monitoring"] -->|HTTP :80| Traefik["Traefik Ingress (k3s)"]
    Traefik -->|"/" & "/api/tournaments"| App["Sports Tournaments Pods (2..5 HPA @60% CPU)"]
    Traefik -->|"/prometheus"| Prom["Prometheus + Alert Rules"]
    Traefik -->|"/grafana"| Graf["Grafana (RED Dashboard)"]

    App -->|"app_rw (ClusterIP :5432)"| PG["PostgreSQL StatefulSet + PVC"]
    App -->|"IAM Role (attachments)"| S3F["S3: dv-rassul-kadyrov-9463-files"]
    Cron["Backup CronJob (43 5 * * * UTC)"] -->|"pg_dump + sha256"| S3B["S3: dv-rassul-kadyrov-9463-backups (7d)"]
    FB["Fluent Bit DaemonSet"] -->|"JSON logs"| CW["CloudWatch Logs (7d)"]
    SSM["AWS SSM SecureString"] -->|"ops/sync-secrets.sh"| K8sSec["K8s Secret (envFrom)"]
    GH["GitHub Actions (CI/CD/Release/Rollback)"] -->|"Self-Hosted Runner + ECR"| App
```

## Run Locally (Docker Compose)

```bash
cp .env.example .env
docker compose up --build
curl -sf http://localhost:8000/readyz
curl -sf http://localhost:8000/api/tournaments
```

Run tests and linter locally:

```bash
pytest -q
ruff check app tests
python scripts/check_password_policy.py
```

## Deploy From Zero (AWS + k3s)

1. **Provision AWS Infrastructure**:
   ```bash
   cd infra/terraform
   terraform init
   terraform apply
   ```
2. **Populate Runtime Secrets in AWS SSM** (never commit or print secret values):
   ```bash
   # Set SecureString values for:
   # /dv-rassul-kadyrov-9463/secret_key
   # /dv-rassul-kadyrov-9463/db_admin_password
   # /dv-rassul-kadyrov-9463/db_rw_password
   # /dv-rassul-kadyrov-9463/db_ro_password
   # /dv-rassul-kadyrov-9463/grafana_admin_password
   ```
3. **Bootstrap k3s Cluster & Secrets**:
   - Register the self-hosted GitHub runner on `dv-rassul-kadyrov-9463-k3s-1`.
   - Run `ops/sync-secrets.sh` on the node to create Kubernetes Secret `dv-rassul-kadyrov-9463-secrets`.
   - Apply `k8s/` manifests (`namespace.yaml`, `configmap.yaml`, `postgres-statefulset.yaml`, `app-deployment.yaml`, `app-service-ingress.yaml`, `app-hpa.yaml`, `backup-cronjob.yaml`, `k8s/monitoring/`, `k8s/logging/`).
4. **Release to Production**:
   - Tag and publish a GitHub Release (`v1.0.0`), then approve the `prod` Environment gate in GitHub Actions (`release.yml`).

## Monitoring, Logging & Dashboards

- **App & Health**: `/` · `/info` · `/healthz` · `/readyz` · `/metrics` · `/api/tournaments`
- **Prometheus**: `/prometheus` (Alerts: `HighErrorRate5xx > 1%`, `HighLatencyP95 > 300ms`, `DatabaseDown`, `NodeHighCPU`)
- **Grafana**: `/grafana/` (provisioned `Sports Tournaments — RED, Node & PostgreSQL` dashboard)
- **CloudWatch Logs**: Log Group `/dv-rassul-kadyrov-9463/k3s/app` (`ap-southeast-2`, 7-day retention)

## Rollback & Troubleshooting Runbook

- **Rollback via GitHub Actions**:
  ```bash
  gh workflow run rollback.yml -f image_tag=<previous-sha-or-tag>
  ```
- **Verify Live Version**:
  ```bash
  curl -sf http://<EIP>/info
  ```
- **Cluster Diagnostics**:
  ```bash
  kubectl -n dv-rassul-kadyrov-9463 get pods,hpa,cronjob -o wide
  kubectl -n dv-rassul-kadyrov-9463 logs deploy/dv-rassul-kadyrov-9463-app --tail=50
  kubectl -n dv-rassul-kadyrov-9463 logs ds/dv-rassul-kadyrov-9463-fluentbit --tail=30
  ```
- **Restore Database from S3**:
  ```bash
  ./ops/restore.sh --latest --yes
  ```

## Architectural Decision Records (ADRs)

- [ADR-0001: Single-Node k3s on EC2 (`t3.small`)](docs/adr/0001-k3s-single-node.md)
- [ADR-0002: Cloud Logging via Fluent Bit DaemonSet to CloudWatch](docs/adr/0002-cloud-logging-fluentbit.md)
- [ADR-0003: AWS SSM Parameter Store & Self-Hosted GitHub Runner](docs/adr/0003-ssm-secrets-and-self-hosted-runner.md)
- [ADR-0004: Self-Hosted PostgreSQL Roles & Automated S3 Backups](docs/adr/0004-postgres-roles-and-s3-backups.md)

## Cost Estimate

Runs under the **AWS Free Plan** (`ap-southeast-2`) with `$1` Zero-Spend and `$5` Monthly budget alerts configured (`$0.00` actual spend; all resources torn down via `terraform destroy` after verification).
