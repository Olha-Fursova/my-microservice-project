terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.0"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
}

provider "kubernetes" {
  host = module.eks.kubernetes_connection.endpoint

  cluster_ca_certificate = base64decode(
    module.eks.kubernetes_connection.ca_data
  )

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args = [
      "eks", "get-token",
      "--region", "eu-north-1",
      "--cluster-name", module.eks.kubernetes_connection.name
    ]
  }
}

provider "helm" {
  kubernetes = {
    host = module.eks.kubernetes_connection.endpoint

    cluster_ca_certificate = base64decode(
      module.eks.kubernetes_connection.ca_data
    )

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args = [
        "eks", "get-token",
        "--region", "eu-north-1",
        "--cluster-name", module.eks.kubernetes_connection.name
      ]
    }
  }
}

# S3 and DynamoDB module
module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "olha-fursova-final-project-tfstate"
  table_name  = "final-project-terraform-locks"
}

# VPC module
module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["eu-north-1a", "eu-north-1b", "eu-north-1c"]
  vpc_name           = "final-project-vpc"
  enable_nat_gateway = true
}

# ECR module
module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "final-project-ecr"
  scan_on_push = true
}

# EKS module
module "eks" {
  source          = "./modules/eks"
  cluster_name    = "final-project-eks"
  cluster_version = "1.35"
  subnet_ids      = module.vpc.private_subnet_ids
  instance_types  = ["m7i-flex.large"]

  depends_on = [module.vpc]
}

# Jenkins module
module "jenkins" {
  source        = "./modules/jenkins"
  namespace     = "jenkins"
  chart_version = "5.15.23"

  cluster_name       = module.eks.cluster_name
  oidc_provider_arn  = module.eks.oidc_provider_arn
  oidc_issuer        = module.eks.oidc_issuer
  ecr_repository_arn = module.ecr.repository_arn

  depends_on = [module.eks]
}

variable "deploy_applications" {
  description = "Enable Argo CD application deployment"
  type        = bool
  default     = false
}

# Argo CD module
module "argo_cd" {
  source              = "./modules/argo_cd"
  namespace           = "argocd"
  chart_version       = "10.20.14"
  deploy_applications = var.deploy_applications

  depends_on = [module.eks]
}

# RDS PostgreSQL module
module "rds" {
  source = "./modules/rds"

  name           = "final-project-db"
  use_aurora     = false
  engine         = "postgres"
  engine_version = "16.16"
  instance_class = "db.t4g.micro"
  multi_az       = false

  database_name     = "devopsdb"
  username          = "dbadmin"
  allocated_storage = 20

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_cidr_blocks = []

  allowed_security_group_ids = [
    module.eks.cluster_security_group_id
  ]

  # Temporary learning infrastructure settings
  backup_retention_period = 1
  deletion_protection     = false
  skip_final_snapshot     = true

  tags = {
    Project     = "final-project"
    Environment = "learning"
    ManagedBy   = "Terraform"
  }
}

# Monitoring module
module "monitoring" {
  source                       = "./modules/monitoring"
  namespace                    = "monitoring"
  chart_version                = "96.11.0"
  metrics_server_chart_version = "3.14.0"

  depends_on = [module.eks]
}