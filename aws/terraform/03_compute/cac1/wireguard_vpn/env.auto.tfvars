# Updated env.auto.tfvars file
project_prefix               = "poc"
environment                  = "sandbox"
region_short                 = "cac1"
region                       = "ca-central-1"
instance_type                = "t2.micro"
wireguard_server_private_key = "/zsoftly/wiregaurd/poc-sandbox-cac1/private-key"
wireguard_server_public_key  = "/zsoftly/wiregaurd/poc-sandbox-cac1/public-key"
tags = {
  Environment       = "poc"
  Project           = "GTM"
  ManagedBy         = "terraform"
  Owner             = "aws@zsoftly.com"
  ManagedBy         = "Terraform"
  Service           = "WireGuard-VPN"
  GitHub_Repository = "aws-infra/aws/terraform/03_compute/cac1/wireguard_vpn"
}

     