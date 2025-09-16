# Updated env.auto.tfvars file
project_prefix             = "poc"
environment                = "sandbox"
region_short               = "cac1"
cluster_version            = "1.31"
cluster_name               = "poc-eks-cluster"
region                     = "ca-central-1"
traefik_helm_chart_version = "20.8.0"

tags = {
  Environment = "poc"
  Project     = "GTM"
  ManagedBy   = "terraform"
}
