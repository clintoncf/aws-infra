# Cloudflare DNS module for GitHub Pages custom domain
module "cloudflare_dns" {
  source = "../module"

  zone_id              = coalesce(var.cloudflare_zone_id_zsoftly_com, data.aws_ssm_parameter.cloudflare_zone_id_zsoftly_com.value)
  cloudflare_api_token = coalesce(var.cloudflare_api_token_zsoftly_com, data.aws_ssm_parameter.cloudflare_api_token_zsoftly_com.value)

  records = []

  additional_records = [
    # GitHub Pages DNS record
    {
      name    = "docs.zsoftly.com"
      type    = "CNAME"
      content = "zsoftly.github.io"
      ttl     = 3600
      proxied = false # Set to false to bypass Cloudflare proxy
    }
  ]
}