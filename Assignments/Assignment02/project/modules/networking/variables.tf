variable "vpc_id" { type = string }
variable "default_route_table_id" { type = string }
variable "subnet_cidr_block" { type = string }
variable "availability_zone" { type = string }
variable "env_prefix" { type = string }
variable "common_tags" { type = map(string) }
