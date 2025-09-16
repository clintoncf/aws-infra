data "aws_eks_cluster_auth" "this" {
  name = module.eks.cluster_name
}

data "aws_ecrpublic_authorization_token" "token" {
  provider = aws.virginia
}

data "aws_availability_zones" "available" {
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

data "aws_vpc" "vpc" {
  filter {
    name   = "tag:Name"
    values = ["poc-sandbox-vpc-cac1"]
  }
}

data "aws_subnets" "private_subnet" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.vpc.id]
  }
  filter {
    name   = "tag:Name"
    values = ["poc-sandbox-priv-app-*"]
  }
}

data "aws_subnets" "public_subnet" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.vpc.id]
  }
  filter {
    name   = "tag:Name"
    values = ["poc-sandbox-pub-sn-*"]
  }
}

data "aws_subnets" "database_subnet" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.vpc.id]
  }
  filter {
    name   = "tag:Name"
    values = ["poc-sandbox-priv-db-sn-*"]
  }
}

# SSO admin data source 
data "aws_iam_roles" "admin" {
  name_regex  = "AWSReservedSSO_Engineering_ADMIN_Permset_*"
  path_prefix = "/aws-reserved/sso.amazonaws.com/"
}