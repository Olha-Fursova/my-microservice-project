# S3 and DynamoDB outputs
output "s3_bucket_url" {
  description = "URL of the S3 bucket"
  value       = module.s3_backend.bucket_url
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table"
  value       = module.s3_backend.dynamodb_table_name
}

# VPC outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = module.vpc.private_subnet_ids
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