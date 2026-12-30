terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

resource "aws_key_pair" "this" {
  key_name   = "${var.project}-key"
  public_key = file(pathexpand(var.public_key_path))
  tags       = local.tags
}

module "network" {
  source  = "./modules/network"
  project = var.project
  my_cidr = "${local.my_ip}/32"
  tags    = local.tags
}

module "compute" {
  source    = "./modules/compute"
  project   = var.project
  instances = local.instances
  tags      = local.tags
  subnet_id = module.network.subnet_id
  key_name  = aws_key_pair.this.key_name
  sg_ids = {
    dashboard = module.network.dashboard_sg_id
    managed   = module.network.managed_sg_id
  }
}
