locals {
  region              = var.region
  vpc_id              = data.aws_vpc.vpc.id
  public_subnet_ids   = tolist(data.aws_subnets.public_subnet.ids)
  private_subnet_ids  = tolist(data.aws_subnets.private_subnet.ids)
  database_subnet_ids = tolist(data.aws_subnets.database_subnet.ids)
  name                = "${var.project_prefix}-${var.environment}-wg-role-${var.region_short}"
}
