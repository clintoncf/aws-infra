variable "tags" {
  description = "A map of tags to add to all resources"
  type        = map(string)
}

variable "region" {
  description = "Region to deploy the resources"
  type        = string
}

variable "project_prefix" {
  description = "Prefix to be used in resource names"
  type        = string
  default     = "poc"
}

variable "environment" {
  description = "Environment (dev, staging, prod, etc.)"
  type        = string
  default     = "sandbox"
}

variable "region_short" {
  description = "Short identifier for the AWS region"
  type        = string
  default     = "cac1"
}

variable "instance_type" {
  description = "EC2 instance type for the WireGuard server"
  type        = string
  default     = "t3.medium"
}

variable "wireguard_server_private_key" {
  description = "SSM parameter name for the WireGuard server private key"
  type        = string
}

variable "wireguard_server_public_key" {
  description = "SSM parameter name for the WireGuard server public key"
  type        = string
}

variable "alarm_actions" {
  description = "List of ARNs to notify when the alarm transitions to ALARM state"
  type        = list(string)
  default     = []
}
