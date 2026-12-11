terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
  }
  backend "s3" {
    bucket         = "ecommerce-tfstate-prod"
    key            = "us-east-1/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

provider "aws" {
  region = local.region
  default_tags {
    tags = local.common_tags
  }
}

locals {
  environment = "prod"
  region      = "us-east-1"
  project     = "ecommerce-platform"
  vpc_cidr    = "10.0.0.0/16"
  common_tags = { Project = local.project, Environment = local.environment, Region = local.region, ManagedBy = "terraform" }
}

module "vpc" {
  source               = "../../modules/vpc"
  name                 = "${local.project}-${local.region}"
  cidr                 = local.vpc_cidr
  private_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  public_subnet_cidrs  = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]
  enable_nat_gateway   = true
  single_nat_gateway   = false
  tags                 = local.common_tags
}

module "eks" {
  source              = "../../modules/eks"
  cluster_name        = "${local.project}-${local.region}"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  node_instance_types = ["t3.large"]
  node_desired_size   = 3
  tags                = local.common_tags
}

module "rds" {
  source              = "../../modules/rds"
  identifier          = "${local.project}-db-${local.region}"
  engine_version      = "15.4"
  instance_class      = "db.r6g.large"
  allocated_storage   = 100
  multi_az            = true
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  backup_retention    = 7
  deletion_protection = true
  tags                = local.common_tags
}

resource "aws_elasticache_subnet_group" "catalog" {
  name       = "${local.project}-cache"
  subnet_ids = module.vpc.private_subnet_ids
}

resource "aws_security_group" "cache" {
  name   = "${local.project}-cache"
  vpc_id = module.vpc.vpc_id

  ingress {
    from_port   = 6379
    to_port     = 6379
    protocol    = "tcp"
    cidr_blocks = [local.vpc_cidr]
  }
}

resource "aws_elasticache_replication_group" "catalog" {
  replication_group_id       = "${local.project}-cache"
  description                = "E-commerce cache"
  engine                     = "redis"
  node_type                  = "cache.r6g.large"
  num_cache_clusters         = 2
  automatic_failover_enabled = true
  multi_az_enabled           = true
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  subnet_group_name          = aws_elasticache_subnet_group.catalog.name
  security_group_ids         = [aws_security_group.cache.id]
}

resource "aws_ecr_repository" "catalog" {
  name = "catalog-service"
}

output "eks_cluster_endpoint" { value = module.eks.cluster_endpoint }
output "rds_endpoint" { value = module.rds.endpoint }
output "redis_endpoint" { value = aws_elasticache_replication_group.catalog.primary_endpoint_address }
