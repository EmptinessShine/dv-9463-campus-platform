resource "aws_cloudwatch_log_group" "app" {
  name              = "/${var.resource_prefix}/k3s/app"
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${var.resource_prefix}-k3s-app-logs"
  }
}

resource "aws_ssm_parameter" "secrets" {
  for_each = toset([
    "secret_key",
    "db_admin_password",
    "db_rw_password",
    "db_ro_password",
    "grafana_admin_password",
  ])

  name        = "/${var.resource_prefix}/${each.key}"
  description = "Managed secret placeholder for ${var.resource_prefix}; actual value set outside Terraform"
  type        = "SecureString"
  value       = "REPLACE_OUTSIDE_TERRAFORM"

  lifecycle {
    ignore_changes = [value]
  }

  tags = {
    Name = "${var.resource_prefix}-${each.key}"
  }
}
