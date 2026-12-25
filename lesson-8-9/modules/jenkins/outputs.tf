output "jenkins_url" {
  value = "http://localhost:8080"
}

output "jenkins_password_command" {
  value = "kubectl get secret jenkins -n ${var.namespace} -o jsonpath='{.data.jenkins-admin-password}' | base64 -d"
}