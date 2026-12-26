# Standard RDS database instance
resource "aws_db_instance" "main" {
  count = var.use_aurora ? 0 : 1

  identifier     = var.name
  engine         = local.engine
  engine_version = data.aws_rds_engine_version.selected.version_actual
  instance_class = local.instance_class

  # Storage configuration
  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  # Database credentials
  db_name                     = var.database_name
  username                    = var.username
  manage_master_user_password = true

  # Network configuration
  port                   = local.port
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.main.id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  # Database parameters
  parameter_group_name = aws_db_parameter_group.main.name

  # Backup and protection
  backup_retention_period = var.backup_retention_period
  deletion_protection     = var.deletion_protection
  skip_final_snapshot     = var.skip_final_snapshot

  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name}-final"

  auto_minor_version_upgrade = true
  engine_lifecycle_support   = "open-source-rds-extended-support-disabled"

  tags = merge(var.tags, {
    Name = var.name
  })
}