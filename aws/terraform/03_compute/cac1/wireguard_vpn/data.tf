data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-202503*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

data "aws_vpc" "vpc" {
  filter {
    name   = "tag:Name"
    values = ["zsoftly-poc-sandbox-vpc-cac1"]
  }
}

data "aws_subnets" "private_subnet" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.vpc.id]
  }
  filter {
    name   = "tag:Name"
    values = ["zsoftly-poc-sandbox-priv-app-*"]
  }
}

data "aws_subnets" "public_subnet" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.vpc.id]
  }
  filter {
    name   = "tag:Name"
    values = ["zsoftly-poc-sandbox-pub-sn-*"]
  }
}

data "aws_subnets" "database_subnet" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.vpc.id]
  }
  filter {
    name   = "tag:Name"
    values = ["zsoftly-poc-sandbox-priv-db-sn-*"]
  }
}

#------------------------------------------------------------
# ssm parameter
#------------------------------------------------------------
data "aws_ssm_parameter" "wg_server_private_key" {
  name = var.wireguard_server_private_key
}

data "aws_ssm_parameter" "wg_server_public_key" {
  name = var.wireguard_server_public_key
}
