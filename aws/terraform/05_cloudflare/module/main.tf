# Cloudflare DNS module for managing DNS records
variable "zone_id" {
  description = "Cloudflare Zone ID"
  type        = string
}

variable "records" {
  description = "List of DNS records to create"
  type = list(object({
    name    = string
    type    = string
    content = string
    ttl     = number
    proxied = bool
  }))
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token for authentication"
  type        = string
  sensitive   = true
  validation {
    condition     = length(var.cloudflare_api_token) > 0
    error_message = "The Cloudflare API token must not be empty."
  }
}

variable "wireguard_eip_allocation_id" {
  description = "Allocation ID of the WireGuard Elastic IP"
  type        = string
  default     = null
}

variable "subdomain_name" {
  description = "Subdomain name to associate with the WireGuard EIP"
  type        = string
  default     = null
  validation {
    condition     = var.subdomain_name == null || can(regex("\\.zsoftly\\.(com|ca)$", var.subdomain_name))
    error_message = "The subdomain name must end with .zsoftly.com or .zsoftly.ca."
  }
}

variable "additional_records" {
  description = "List of additional DNS records to create (e.g., CNAME, TXT, MX)"
  type = list(object({
    name    = string
    type    = string
    content = string
    ttl     = number
    proxied = optional(bool, false)
  }))
  default = []
}

terraform {
  # Terraform version constraints
  required_version = ">= 1.7.5, < 1.12.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = ">= 4.0.0, < 5.0.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.6.0, < 7.0.0"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

provider "aws" {
  region = "ca-central-1"
}

# Only fetch WireGuard EIP if allocation ID is provided
data "aws_eip" "wireguard" {
  count = var.wireguard_eip_allocation_id != null ? 1 : 0
  id    = var.wireguard_eip_allocation_id
}

resource "cloudflare_record" "dns_records" {
  for_each = { for record in var.records : record.name => record }

  zone_id = var.zone_id
  name    = each.value.name
  type    = each.value.type
  content = each.value.content
  ttl     = each.value.proxied == true ? 1 : each.value.ttl
  proxied = each.value.proxied
}

resource "cloudflare_record" "additional_records" {
  for_each = { for record in var.additional_records : record.name => record }

  zone_id = var.zone_id
  name    = each.value.name
  type    = each.value.type
  content = each.value.content
  ttl     = lookup(each.value, "proxied", false) == true ? 1 : each.value.ttl
  proxied = lookup(each.value, "proxied", false)
}