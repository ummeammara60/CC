terraform {
  required_providers {
    aws  = { source = "hashicorp/aws" }
    http = { source = "hashicorp/http" }
  }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_vpc" "myapp_vpc" {
  cidr_block           = var.vpc_cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(local.common_tags, { Name = "${local.name_prefix}-vpc" })

  lifecycle {
    precondition {
      condition = (
        tonumber(split("/", var.subnet_cidr_block)[1]) >= tonumber(split("/", var.vpc_cidr_block)[1]) &&
        cidrhost("${cidrhost(var.subnet_cidr_block, 0)}/${split("/", var.vpc_cidr_block)[1]}", 0) == cidrhost(var.vpc_cidr_block, 0)
      )
      error_message = "Subnet CIDR must be inside the VPC CIDR."
    }
  }
}

module "networking" {
  source                 = "./modules/networking"
  vpc_id                 = aws_vpc.myapp_vpc.id
  default_route_table_id = aws_vpc.myapp_vpc.default_route_table_id
  subnet_cidr_block      = var.subnet_cidr_block
  availability_zone      = var.availability_zone
  env_prefix             = var.env_prefix
  common_tags            = local.common_tags
}

module "security" {
  source      = "./modules/security"
  vpc_id      = aws_vpc.myapp_vpc.id
  env_prefix  = var.env_prefix
  my_ip       = local.my_ip
  common_tags = local.common_tags
}

module "nginx_server" {
  source            = "./modules/webserver"
  depends_on        = [module.networking]
  env_prefix        = var.env_prefix
  instance_name     = "nginx-proxy"
  instance_type     = var.instance_type
  ami_id            = var.ami_id
  availability_zone = var.availability_zone
  subnet_id         = module.networking.subnet_id
  security_group_id = module.security.nginx_sg_id
  public_key        = var.public_key
  script_path       = "scripts/nginx-setup.sh"
  instance_suffix   = "nginx"
  common_tags       = local.common_tags
}

module "backend_servers" {
  for_each   = { for server in local.backend_servers : server.name => server }
  depends_on = [module.networking]

  source            = "./modules/webserver"
  env_prefix        = var.env_prefix
  instance_name     = each.value.name
  instance_type     = var.instance_type
  ami_id            = var.ami_id
  availability_zone = var.availability_zone
  subnet_id         = module.networking.subnet_id
  security_group_id = module.security.backend_sg_id
  public_key        = var.public_key
  script_path       = each.value.script_path
  instance_suffix   = each.value.suffix
  common_tags       = local.common_tags
}
