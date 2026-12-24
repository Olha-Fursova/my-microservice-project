terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
}

# S3 and DynamoDB module
module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "olha-fursova-lesson-7-tfstate"
  table_name  = "lesson-7-terraform-locks"
}

# VPC module
module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["eu-north-1a", "eu-north-1b", "eu-north-1c"]
  vpc_name           = "lesson-7-vpc"
}

# ECR module
module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "lesson-7-ecr"
  scan_on_push = true
}

# EKS module
module "eks" {
  source          = "./modules/eks"
  cluster_name    = "lesson-7-eks"
  cluster_version = "1.35"
  subnet_ids      = module.vpc.private_subnet_ids
  instance_types  = ["c7i-flex.large"]

  depends_on = [module.vpc]
}