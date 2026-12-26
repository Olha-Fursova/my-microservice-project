variable "name" {
  description = "Name prefix for database resources"
  type        = string
  default     = "lesson-db"
}

variable "use_aurora" {
  description = "Create Aurora instead of a standard RDS instance"
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine: postgres or mysql"
  type        = string
  default     = "postgres"

  validation {
    condition     = contains(["postgres", "mysql"], var.engine)
    error_message = "Engine must be postgres or mysql."
  }
}

variable "engine_version" {
  description = "Database engine version; null uses an AWS default version"
  type        = string
  default     = null
}

variable "instance_class" {
  description = "Database instance class; null selects a default for the deployment type"
  type        = string
  default     = null
}

variable "multi_az" {
  description = "Enable Multi-AZ for RDS or add a reader instance for Aurora"
  type        = bool
  default     = false
}

variable "allocated_storage" {
  description = "Allocated storage in GiB for standard RDS"
  type        = number
  default     = 20
}

variable "database_name" {
  description = "Initial database name"
  type        = string
  default     = "devops_db"
}

variable "username" {
  description = "Database master username"
  type        = string
  default     = "dbadmin"
}

variable "vpc_id" {
  description = "ID of the VPC where the database is deployed"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for the DB subnet group"
  type        = list(string)
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access the database"
  type        = list(string)
  default     = []
}

variable "allowed_security_group_ids" {
  description = "Security groups allowed to access the database"
  type        = list(string)
  default     = []
}

variable "parameters" {
  description = "Additional database parameter overrides"
  type        = map(string)
  default     = {}
}

variable "backup_retention_period" {
  description = "Number of days to retain automated backups"
  type        = number
  default     = 7
}

variable "deletion_protection" {
  description = "Protect the database against accidental deletion"
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot when deleting the database"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}