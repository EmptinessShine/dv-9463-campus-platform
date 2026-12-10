variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "ap-southeast-2"
}

variable "resource_prefix" {
  description = "Personal variant prefix for all cloud and Kubernetes resources"
  type        = string
  default     = "dv-rassul-kadyrov-9463"
}

variable "vpc_cidr" {
  description = "Personal variant VPC CIDR block"
  type        = string
  default     = "10.227.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Public subnet CIDR inside the VPC"
  type        = string
  default     = "10.227.1.0/24"
}

variable "private_subnet_cidr" {
  description = "Private subnet CIDR inside the VPC (isolated from internet)"
  type        = string
  default     = "10.227.2.0/24"
}

variable "instance_type" {
  description = "EC2 instance type for the k3s-1-node server (Free-Tier eligible m7i-flex.large or t3.small)"
  type        = string
  default     = "m7i-flex.large"
}

variable "admin_cidr" {
  description = "Optional /32 CIDR allowed for SSH (22) and k3s API (6443). Leave empty to use AWS SSM Session Manager only."
  type        = string
  default     = ""
}

variable "backup_retention_days" {
  description = "Lifecycle retention in days for PostgreSQL backups in S3"
  type        = number
  default     = 7
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention in days"
  type        = number
  default     = 7
}

variable "github_repo" {
  description = "GitHub repository allowed to assume the OIDC CI/CD role"
  type        = string
  default     = "EmptinessShine/dv-9463-campus-platform"
}

variable "create_github_oidc_provider" {
  description = "Whether to create the GitHub Actions OIDC provider in AWS IAM"
  type        = bool
  default     = true
}
