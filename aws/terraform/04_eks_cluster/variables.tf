variable "account_number" {
  description = "The aws account where resources will be deployed to"
  default     = "748810633893"
}

variable "cluster_name" {
  type = string
}

variable "cluster_version" {
  description = "EKS cluster version."
  type        = string
}

variable "tags" {
  description = "A map of tags to add to all resources"
  type        = map(string)
}

variable "region" {
  description = "Region to deploy the resources"
  type        = string
}

variable "enable_traefik_helm_release" {
  type        = bool
  default     = true
  description = "Enable/disable Traefik Helm chart deployment on EKS"
}

variable "traefik_helm_repository" {
  type        = string
  default     = "https://traefik.github.io/charts"
  description = "Traefik Helm chart repository URL"
}

variable "traefik_helm_chart" {
  type        = string
  default     = "traefik"
  description = "Traefik Helm chart name"
}

variable "traefik_helm_release_name" {
  type        = string
  default     = "traefik"
  description = "Traefik Helm release name"
}

variable "traefik_helm_chart_version" {
  type        = string
  description = "Traefik Helm chart version to deploy"
}
variable "traefik_helm_chart_timeout_seconds" {
  type        = number
  default     = 300
  description = "Timeout value for Helm chart install/upgrade operations"
}

variable "traefik_k8s_namespace" {
  type        = string
  default     = "traefik"
  description = "Kubernetes namespace to use for the Traefik Helm release"
}