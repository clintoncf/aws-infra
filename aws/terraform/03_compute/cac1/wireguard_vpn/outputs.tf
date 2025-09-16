output "instance_private_ip" {
  value = aws_instance.instance.private_ip
}

output "instance_private_dns" {
  value = aws_instance.instance.private_dns
}

output "instance_public_dns" {
  value = aws_instance.instance.public_dns
}

output "instance_public_ip" {
  value = aws_eip.eip.public_ip
}

output "wireguard_server_public_key" {
  value     = data.aws_ssm_parameter.wg_server_public_key.value
  sensitive = true
}
