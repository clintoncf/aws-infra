
locals {
  cluster_version                  = "1.30"
  region                           = var.region
  node_group_name                  = "managed-ondemand"
  node_iam_role_name               = module.eks_blueprints_addons.karpenter.node_iam_role_name
  vpc_cidr                         = "10.0.0.0/16"
  azs                              = slice(data.aws_availability_zones.available.names, 0, 3)
  vpc_id                           = data.aws_vpc.vpc.id
  public_subnet_ids                = tolist(data.aws_subnets.public_subnet.ids)
  private_subnet_ids               = tolist(data.aws_subnets.private_subnet.ids)
  database_subnet_ids              = tolist(data.aws_subnets.database_subnet.ids)
  managed_node_group_name          = "${var.cluster_name}-nodegroup"
  managed_node_name                = "${var.cluster_name}-node"
  managed_node_group_iam_role_name = "${var.cluster_name}-managed-nodegroup-role"
  launch_template_name             = "${var.cluster_name}-launch-template"
}
