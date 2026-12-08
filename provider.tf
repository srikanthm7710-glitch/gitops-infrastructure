terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region

  # Added to everything Terraform creates, so the cost can be found in AWS Billing.
  default_tags {
    tags = {
      Project   = "gitops-store"
      ManagedBy = "terraform"
    }
  }
}
