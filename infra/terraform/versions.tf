terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }

  # Optional remote state backend (never commit terraform.tfstate to git):
  # backend "s3" {
  #   bucket       = "dv-rassul-kadyrov-9463-tfstate"
  #   key          = "prod/terraform.tfstate"
  #   region       = "ap-southeast-2"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = var.resource_prefix
      Theme     = "sports-tournaments"
      Owner     = "S23070505"
      ManagedBy = "terraform"
    }
  }
}
