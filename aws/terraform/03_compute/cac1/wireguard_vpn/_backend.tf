terraform {
  backend "s3" {
    bucket = "zsoftly-poc-sandbox-terraform-cac1"
    key    = "aws/terraform/03_compute/cac1/wireguard_vpn"
    region = "ca-central-1"
  }
}
