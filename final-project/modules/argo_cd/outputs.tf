output "argocd_url" {
  description = "Local Argo CD URL via port-forward"
  value       = "https://localhost:8081"
}

output "argocd_password_command" {
  description = "Command to retrieve the initial admin password"
  value       = "kubectl -n ${var.namespace} get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}