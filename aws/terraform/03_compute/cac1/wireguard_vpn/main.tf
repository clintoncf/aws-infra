resource "aws_iam_role" "wireguard" {
  name = "ec2-ssm-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })
  tags = merge(var.tags, { Name = "ec2-ssm-role" })
}

resource "aws_iam_role_policy" "s3_policy" {
  name = "wireguard-s3-access-policy"
  role = aws_iam_role.wireguard.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:Get*",
          "s3:Put*",
          "s3:List*",
          "s3:AbortMultipartUpload"

        ]
        Effect = "Allow"
        Resource = [
          "${aws_s3_bucket.wireguard_backups.arn}",
          "${aws_s3_bucket.wireguard_backups.arn}/*"
        ]
      },
      {
        Action = [
          "ssm:*"
        ]
        Effect   = "Allow"
        Resource = ["*"]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.wireguard.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "cloudwatch" {
  role       = aws_iam_role.wireguard.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_security_group" "security_group" {
  name_prefix = "wireguard-vpn-sg-"
  vpc_id      = local.vpc_id
  description = "Allow all inbound and outbound traffic"
  tags        = merge({ Name = "wireguard-vpn-security-group" })
}

/*
Might need to add these rules back in the future
resource "aws_security_group_rule" "allow_ssh" {
  type              = "ingress"
  from_port         = 22
  to_port           = 22
  protocol          = "tcp"
  description       = "Allow inbound traffic ssh"
  security_group_id = aws_security_group.security_group.id
  cidr_blocks       = ["0.0.0.0/0"]
}
resource "aws_security_group_rule" "allow_dns_udp" {
  type              = "ingress"
  from_port         = 53
  to_port           = 53
  protocol          = "udp"
  description       = "Allow inbound traffic dns"
  security_group_id = aws_security_group.security_group.id
  cidr_blocks       = ["0.0.0.0/0"]
}

resource "aws_security_group_rule" "allow_dns_tcp" {
  type              = "ingress"
  from_port         = 53
  to_port           = 53
  protocol          = "tcp"
  description       = "Allow inbound traffic dns"
  security_group_id = aws_security_group.security_group.id
  cidr_blocks       = ["0.0.0.0/0"]
}
resource "aws_security_group_rule" "allow_https" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  description       = "Allow inbound traffic https"
  security_group_id = aws_security_group.security_group.id
  cidr_blocks       = ["0.0.0.0/0"]
}
*/


resource "aws_security_group_rule" "allow_wiregaurd" {
  type              = "ingress"
  from_port         = 51820
  to_port           = 51820
  description       = "Allow inbound traffic udp for wiregaurd"
  protocol          = "udp"
  security_group_id = aws_security_group.security_group.id
  cidr_blocks       = ["0.0.0.0/0"]
}

resource "aws_security_group_rule" "allow_all_outbound" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  security_group_id = aws_security_group.security_group.id
  cidr_blocks       = ["0.0.0.0/0"]
}

data "template_file" "user_data" {
  template = file("${path.module}/templates/user_data.txt.tpl")
  vars = {
    s3_backup_bucket      = "${aws_s3_bucket.wireguard_backups.id}"
    wg_server_address     = "10.250.0.0/23"
    wg_server_port        = "51820"
    wg_server_private_key = data.aws_ssm_parameter.wg_server_private_key.value
  }
}


resource "aws_instance" "instance" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  monitoring             = true
  subnet_id              = local.public_subnet_ids[0]
  vpc_security_group_ids = [aws_security_group.security_group.id]
  iam_instance_profile   = aws_iam_instance_profile.instance_profile.name
  user_data              = base64encode(data.template_file.user_data.rendered)
  root_block_device {
    volume_size           = 60
    volume_type           = "gp3"
    delete_on_termination = true
    encrypted             = true
    tags                  = merge({ Name = "wireguard-vpn-server-root-volume" })
  }
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tags = merge({ Name = "wireguard-vpn-server" })
  lifecycle {
    ignore_changes = [ami]
  }
}

resource "aws_iam_instance_profile" "instance_profile" {
  name_prefix = "wireguard-instance-profile-"
  role        = aws_iam_role.wireguard.name
  tags        = merge({ Name = "ec2-ssm-instance-profile" })
}

resource "aws_eip" "eip" {
  instance = aws_instance.instance.id
  domain   = "vpc"
  tags     = merge({ Name = "wireguard-vpn-server-eip" })
}

resource "aws_s3_bucket" "wireguard_backups" {
  bucket        = "zsoftly-${var.project_prefix}-${var.environment}-wg-backups-${var.region_short}"
  force_destroy = true
  tags          = merge({})
}

resource "aws_s3_bucket_versioning" "wireguard_backups" {
  bucket = aws_s3_bucket.wireguard_backups.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "lifecycle_configuration" {
  bucket = aws_s3_bucket.wireguard_backups.id
  rule {
    id     = "wireguard-backups-rule"
    status = "Enabled"
    filter {
      prefix = "wireguard/"
    }
    # expire current (latest) object versions after 90 days
    expiration {
      days = 90
    }
    # once more than 10 newer versions exist, delete older noncurrent versions
    noncurrent_version_expiration {
      newer_noncurrent_versions = 10
      noncurrent_days           = 90
    }
  }
}

# Create CloudWatch alarms for monitoring
resource "aws_cloudwatch_metric_alarm" "wireguard_cpu" {
  alarm_name          = "${var.project_prefix}-${var.environment}-wg-cpu-alarm-${var.region_short}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "This metric monitors EC2 CPU utilization"

  dimensions = {
    InstanceId = aws_instance.instance.id
  }

  alarm_actions = var.alarm_actions
  ok_actions    = var.alarm_actions

  tags = merge({
    Name = "${var.project_prefix}-${var.environment}-wg-cpu-alarm-${var.region_short}"
  })
}

resource "aws_cloudwatch_metric_alarm" "wireguard_status" {
  alarm_name          = "${var.project_prefix}-${var.environment}-wg-status-alarm-${var.region_short}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "StatusCheckFailed"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Maximum"
  threshold           = 0
  alarm_description   = "This metric monitors EC2 status"

  dimensions = {
    InstanceId = aws_instance.instance.id
  }

  alarm_actions = var.alarm_actions
  ok_actions    = var.alarm_actions

  tags = merge({
    Name = "${var.project_prefix}-${var.environment}-wg-status-alarm-${var.region_short}"
  })
}