output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public.id
}

output "private_subnet_id" {
  description = "ID of the private subnet"
  value       = aws_subnet.private.id
}

output "k3s_instance_id" {
  description = "EC2 instance ID of the k3s-1-node server"
  value       = aws_instance.k3s.id
}

output "k3s_public_ip" {
  description = "Elastic IP attached to the k3s node"
  value       = aws_eip.k3s.public_ip
}

output "k3s_private_ip" {
  description = "Private IP of the k3s node"
  value       = aws_instance.k3s.private_ip
}

output "ecr_repository_url" {
  description = "Amazon ECR repository URL"
  value       = aws_ecr_repository.app.repository_url
}

output "files_bucket_name" {
  description = "S3 bucket name for app attachments"
  value       = aws_s3_bucket.files.bucket
}

output "backups_bucket_name" {
  description = "S3 bucket name for PostgreSQL backups"
  value       = aws_s3_bucket.backups.bucket
}

output "cloudwatch_log_group" {
  description = "CloudWatch Log Group for Fluent Bit pod logs"
  value       = aws_cloudwatch_log_group.app.name
}

output "github_ci_role_arn" {
  description = "IAM Role ARN assumed by GitHub Actions via OIDC"
  value       = aws_iam_role.github_ci.arn
}

output "ssm_parameter_prefix" {
  description = "Prefix in AWS SSM Parameter Store for SecureString secrets"
  value       = "/${var.resource_prefix}"
}
