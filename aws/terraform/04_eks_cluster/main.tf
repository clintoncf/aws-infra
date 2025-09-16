################################################################################
# Cluster
################################################################################
module "eks" {
  source                         = "terraform-aws-modules/eks/aws"
  version                        = "20.23.0"
  cluster_name                   = var.cluster_name
  cluster_version                = var.cluster_version
  cluster_endpoint_public_access = true
  cluster_addons = {
    kube-proxy = { most_recent = true }
    coredns    = { most_recent = true }
    vpc-cni = {
      most_recent    = true
      before_compute = true
      configuration_values = jsonencode({
        env = {
          ENABLE_PREFIX_DELEGATION = "true"
          WARM_PREFIX_TARGET       = "1"
        }
      })
    }
  }

  vpc_id                                   = local.vpc_id
  subnet_ids                               = local.private_subnet_ids
  create_cloudwatch_log_group              = false
  create_cluster_security_group            = false
  create_node_security_group               = false
  authentication_mode                      = "API_AND_CONFIG_MAP"
  cluster_enabled_log_types                = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
  cloudwatch_log_group_retention_in_days   = 7
  enable_cluster_creator_admin_permissions = true
  eks_managed_node_groups = {
    application = {
      node_group_name            = "application-ondemand"
      ami_type                   = "BOTTLEROCKET_x86_64"
      instance_types             = ["t3.large"]
      create_security_group      = false
      iam_role_attach_cni_policy = true
      subnet_ids                 = local.private_subnet_ids
      name                       = local.managed_node_group_name
      iam_role_use_name_prefix   = false
      iam_role_name              = local.managed_node_group_iam_role_name
      max_size                   = 2
      desired_size               = 1
      min_size                   = 1
      ebs_optimized              = true
      enable_monitoring          = true
      iam_role_additional_policies = {
        AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
      }
      labels = {
        node-type   = "applications",
        environment = "sandbox",
        tier        = "frontend",

      }
      update_config = {
        max_unavailable_percentage = 50
      }
      tags = { #this can be optional or passed as a variable
        "Environment" = "sandbox"
        "Name"        = "applications"
      }
    }
    /*
    database = {
      node_group_name       = "database-ondemand"
      ami_type              = "BOTTLEROCKET_x86_64"
      instance_types        = ["t3.large"]
      create_security_group = false
      subnet_ids            = local.private_subnet_ids
      max_size              = 1
      desired_size          = 1
      min_size              = 1
      labels = {
        node-type = "database"
      }
    }
    */
  }
  access_entries = { #Admin Acces to EKS Cluster with SSO Credentials
    operators = {
      principal_arn = tolist(data.aws_iam_roles.admin.arns)[0]
      policy_associations = {
        operators = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  tags = merge(var.tags, {
    "karpenter.sh/discovery" = var.cluster_name #For karpenter
  })
}

################################################################################
# EKS Blueprints Addons
################################################################################
module "eks_blueprints_addons" {
  source              = "aws-ia/eks-blueprints-addons/aws"
  version             = "~> 1.16"
  cluster_name        = module.eks.cluster_name
  cluster_endpoint    = module.eks.cluster_endpoint
  cluster_version     = module.eks.cluster_version
  oidc_provider_arn   = module.eks.oidc_provider_arn
  enable_external_dns = true
  external_dns = { #https://kubernetes-sigs.github.io/external-dns/latest/docs/tutorials/cloudflare/#manifest-for-clusters-with-rbac-enabled
    name             = "external-dns"
    chart_version    = "1.12.2"
    repository       = "https://kubernetes-sigs.github.io/external-dns/"
    namespace        = "external-dns"
    create_namespace = true
    # values        = [templatefile("${path.module}/values.yaml", {})] #pass vars here
  }
  # enable_aws_load_balancer_controller = true #https://kubernetes-sigs.github.io/aws-load-balancer-controller/v2.3/guide/service/annotations/
  # aws_load_balancer_controller = {
  #   set = [
  #     {
  #       name  = "vpcId"
  #       value = local.vpc_id
  #     },
  #     {
  #       name  = "podDisruptionBudget.maxUnavailable"
  #       value = 1
  #     },
  #     {
  #       name  = "enableServiceMutatorWebhook"
  #       value = "false"
  #     }
  #   ]
  # }
  tags = var.tags
}

resource "kubernetes_secret" "cloudflare" {
  metadata {
    name      = "cloudflare"
    namespace = "external-dns"
  }
  data = { #This needs to be updated to use API Token or Secrets
    username = base64encode("admin")
    password = base64encode("P4ssw0rd")
  }
  type = "kubernetes.io/basic-auth"
  depends_on = [
    module.eks_blueprints_addons
  ]
}
