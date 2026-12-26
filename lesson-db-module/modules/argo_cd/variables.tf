variable "namespace" {
  description = "Kubernetes namespace for Argo CD"
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "Argo CD Helm chart version"
  type        = string
  default     = "10.20.14"
}

variable "deploy_applications" {
  description = "Deploy Argo CD applications"
  type        = bool
  default     = false
}