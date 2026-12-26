# Database configuration
locals {
  engine = var.use_aurora ? (
    var.engine == "postgres" ? "aurora-postgresql" : "aurora-mysql"
  ) : var.engine

  port = var.engine == "postgres" ? 5432 : 3306

  instance_class = coalesce(
    var.instance_class,
    var.use_aurora ? "db.t4g.medium" : "db.t4g.micro"
  )

  default_parameters = var.engine == "postgres" ? tomap({
    max_connections = "50"
    log_statement   = "ddl"
    work_mem        = "4096"
    }) : tomap({
    max_connections = "50"
    slow_query_log  = "1"
    long_query_time = "2"
  })
}

# Automatically determine the engine version and parameter group family
data "aws_rds_engine_version" "selected" {
  engine       = local.engine
  version      = var.engine_version
  default_only = var.engine_version == null
  latest       = true
}

# DB Subnet Group
resource "aws_db_subnet_group" "main" {
  name       = "${var.name}-subnets"
  subnet_ids = var.subnet_ids

  tags = merge(var.tags, {
    Name = "${var.name}-subnets"
  })
}

# Security Group
resource "aws_security_group" "main" {
  name_prefix = "${var.name}-db-"
  description = "Control access to the database"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = length(var.allowed_cidr_blocks) > 0 ? [var.allowed_cidr_blocks] : []

    content {
      from_port   = local.port
      to_port     = local.port
      protocol    = "tcp"
      cidr_blocks = ingress.value
    }
  }

  dynamic "ingress" {
    for_each = length(var.allowed_security_group_ids) > 0 ? [var.allowed_security_group_ids] : []

    content {
      from_port       = local.port
      to_port         = local.port
      protocol        = "tcp"
      security_groups = ingress.value
    }
  }

  tags = merge(var.tags, {
    Name = "${var.name}-db-sg"
  })
}

# DB Parameter Group
resource "aws_db_parameter_group" "main" {
  name_prefix = "${var.name}-${local.engine}-"
  family      = data.aws_rds_engine_version.selected.parameter_group_family
  description = "Custom database parameters"

  dynamic "parameter" {
    for_each = merge(local.default_parameters, var.parameters)

    content {
      name         = parameter.key
      value        = parameter.value
      apply_method = "pending-reboot"
    }
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = var.tags
}