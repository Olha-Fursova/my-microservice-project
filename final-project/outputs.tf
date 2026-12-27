# VPC outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

# Database outputs
output "database_type" {
  value = module.rds.database_type
}

output "database_engine" {
  value = module.rds.engine
}

output "database_engine_version" {
  value = module.rds.engine_version
}

output "database_endpoint" {
  value = module.rds.endpoint
}

output "database_reader_endpoint" {
  value = module.rds.reader_endpoint
}

output "database_port" {
  value = module.rds.port
}

output "database_name" {
  value = module.rds.database_name
}

output "database_username" {
  value = module.rds.username
}

output "database_security_group_id" {
  value = module.rds.security_group_id
}

output "database_subnet_group_name" {
  value = module.rds.subnet_group_name
}

output "database_parameter_group_name" {
  value = module.rds.parameter_group_name
}

output "database_secret_arn" {
  value = module.rds.master_user_secret_arn
}

# S3 and DynamoDB outputs
output "s3_bucket_url" {
  description = "URL of the Terraform state bucket"
  value       = module.s3_backend.bucket_url
}

output "dynamodb_table_name" {
  description = "Name of the Terraform state locking table"
  value       = module.s3_backend.dynamodb_table_name
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}
# ECR output
output "ecr_repository_url" {
  description = "URL of the ECR repository"
  value       = module.ecr.repository_url
}

# EKS outputs
output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "Endpoint of the EKS cluster"
  value       = module.eks.cluster_endpoint
}

output "eks_node_group_name" {
  description = "Name of the EKS managed node group"
  value       = module.eks.node_group_name
}

output "jenkins_url" {
  value = module.jenkins.jenkins_url
}

output "jenkins_password_command" {
  value = module.jenkins.jenkins_password_command
}

output "argocd_url" {
  value = module.argo_cd.argocd_url
}

output "argocd_password_command" {
  value = module.argo_cd.argocd_password_command
}

# Monitoring outputs
output "grafana_url" {
  value = module.monitoring.grafana_url
}

output "prometheus_url" {
  value = module.monitoring.prometheus_url
}

output "grafana_password_command" {
  value = module.monitoring.grafana_password_command
}