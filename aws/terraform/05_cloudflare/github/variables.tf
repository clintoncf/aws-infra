# AWS Parameter Store data sources for zsoftly.com Cloudflare credentials
data "aws_ssm_parameter" "cloudflare_zone_id_zsoftly_com" {
  name = "/zsoftly/cloudflare/zsoftly_com/zone_id"
}

data "aws_ssm_parameter" "cloudflare_api_token_zsoftly_com" {
  name = "/zsoftly/cloudflare/zsoftly_com/api_token"
}

variable "cloudflare_zone_id_zsoftly_com" {
  description = "Cloudflare Zone ID for zsoftly.com domain"
  type        = string
  default     = null
}

variable "cloudflare_api_token_zsoftly_com" {
  description = "Cloudflare API token for authentication for zsoftly.com"
  type        = string
  sensitive   = true
  default     = null
}