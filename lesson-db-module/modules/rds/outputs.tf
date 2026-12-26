output "database_type" {
  description = "Type of the deployed database"
  value       = var.use_aurora ? "Aurora" : "RDS"
}

output "engine" {
  description = "Database engine"
  value       = local.engine
}

output "engine_version" {
  description = "Selected database engine version"
  value       = data.aws_rds_engine_version.selected.version_actual
}

output "endpoint" {
  description = "Database endpoint for read and write connections"
  value       = var.use_aurora ? aws_rds_cluster.main[0].endpoint : aws_db_instance.main[0].address
}

output "reader_endpoint" {
  description = "Aurora reader endpoint"
  value       = var.use_aurora ? aws_rds_cluster.main[0].reader_endpoint : null
}

output "port" {
  description = "Database connection port"
  value       = local.port
}

output "database_name" {
  description = "Name of the database"
  value       = var.database_name
}

output "username" {
  description = "Master database username"
  value       = var.username
}

output "security_group_id" {
  description = "ID of the database security group"
  value       = aws_security_group.main.id
}

output "subnet_group_name" {
  description = "Name of the DB subnet group"
  value       = aws_db_subnet_group.main.name
}

output "parameter_group_name" {
  description = "Name of the DB parameter group"
  value       = aws_db_parameter_group.main.name
}

output "master_user_secret_arn" {
  description = "ARN of the database credentials in AWS Secrets Manager"
  value = var.use_aurora ? (
    aws_rds_cluster.main[0].master_user_secret[0].secret_arn
  ) : aws_db_instance.main[0].master_user_secret[0].secret_arn
}