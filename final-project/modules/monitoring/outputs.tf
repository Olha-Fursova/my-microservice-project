output "grafana_url" {
  description = "Grafana local access URL"
  value       = "http://localhost:3000"
}

output "prometheus_url" {
  description = "Prometheus local access URL"
  value       = "http://localhost:9090"
}

output "grafana_password_command" {
  description = "Command to retrieve the Grafana admin password"
  value       = "kubectl -n ${var.namespace} get secret grafana -o jsonpath='{.data.admin-password}' | base64 -d"
}