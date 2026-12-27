# Determine availability zones for Aurora Multi-AZ
data "aws_subnet" "aurora" {
  count = var.use_aurora && var.multi_az ? length(var.subnet_ids) : 0

  id = var.subnet_ids[count.index]
}

locals {
  aurora_availability_zones = sort(distinct([
    for subnet in data.aws_subnet.aurora : subnet.availability_zone
  ]))
}

# Aurora Cluster
resource "aws_rds_cluster" "main" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier = var.name
  engine             = local.engine
  engine_version     = data.aws_rds_engine_version.selected.version_actual
  engine_mode        = "provisioned"

  # Database credentials
  database_name               = var.database_name
  master_username             = var.username
  manage_master_user_password = true

  # Network configuration
  port                   = local.port
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.main.id]

  # Storage and backup configuration
  storage_encrypted       = true
  backup_retention_period = var.backup_retention_period
  deletion_protection     = var.deletion_protection
  skip_final_snapshot     = var.skip_final_snapshot

  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name}-final"

  engine_lifecycle_support = "open-source-rds-extended-support-disabled"

  lifecycle {
    precondition {
      condition     = !var.multi_az || length(local.aurora_availability_zones) >= 2
      error_message = "Aurora Multi-AZ requires subnets in at least two availability zones."
    }
  }

  tags = merge(var.tags, {
    Name = var.name
  })
}

# Aurora Writer Instance
resource "aws_rds_cluster_instance" "writer" {
  count = var.use_aurora ? 1 : 0

  identifier         = "${var.name}-writer"
  cluster_identifier = aws_rds_cluster.main[0].id
  engine             = aws_rds_cluster.main[0].engine
  engine_version     = aws_rds_cluster.main[0].engine_version
  instance_class     = local.instance_class

  db_subnet_group_name    = aws_db_subnet_group.main.name
  db_parameter_group_name = aws_db_parameter_group.main.name

  availability_zone = var.multi_az ? try(local.aurora_availability_zones[0], null) : null

  publicly_accessible        = false
  auto_minor_version_upgrade = true
  promotion_tier             = 0

  tags = merge(var.tags, {
    Name = "${var.name}-writer"
  })
}

# Optional Aurora Reader Instance
resource "aws_rds_cluster_instance" "reader" {
  count = var.use_aurora && var.multi_az ? 1 : 0

  identifier         = "${var.name}-reader"
  cluster_identifier = aws_rds_cluster.main[0].id
  engine             = aws_rds_cluster.main[0].engine
  engine_version     = aws_rds_cluster.main[0].engine_version
  instance_class     = local.instance_class

  db_subnet_group_name    = aws_db_subnet_group.main.name
  db_parameter_group_name = aws_db_parameter_group.main.name

  availability_zone = try(local.aurora_availability_zones[1], null)

  publicly_accessible        = false
  auto_minor_version_upgrade = true
  promotion_tier             = 1

  depends_on = [aws_rds_cluster_instance.writer]

  tags = merge(var.tags, {
    Name = "${var.name}-reader"
  })
}