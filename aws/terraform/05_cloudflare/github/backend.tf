terraform {
  # Terraform version constraints
  required_version = ">= 1.7.5, < 1.12.0"

  backend "s3" {
    bucket = "zsoftly-poc-sandbox-terraform-cac1"
    key    = "aws/terraform/05_cloudflare/github"
    region = "ca-central-1"
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.6.0, < 7.0.0"
    }
  }
}