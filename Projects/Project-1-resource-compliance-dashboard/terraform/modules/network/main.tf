variable "project" { type = string }
variable "my_cidr" { type = string }
variable "tags" { type = map(string) }

resource "aws_vpc" "this" {
  cidr_block = "10.20.0.0/16"
  tags       = merge(var.tags, { Name = "${var.project}-vpc" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = var.tags
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = "10.20.1.0/24"
  map_public_ip_on_launch = true
  tags                    = merge(var.tags, { Name = "${var.project}-public" })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }
  tags = var.tags
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "sg" {
  for_each = toset(["dashboard", "managed"])
  name     = "${var.project}-${each.key}-sg"
  vpc_id   = aws_vpc.this.id
  tags     = var.tags
}

resource "aws_vpc_security_group_ingress_rule" "admin" {
  for_each          = { d22 = ["dashboard", 22], d80 = ["dashboard", 80], d443 = ["dashboard", 443], m22 = ["managed", 22] }
  security_group_id = aws_security_group.sg[each.value[0]].id
  cidr_ipv4         = var.my_cidr
  from_port         = each.value[1]
  to_port           = each.value[1]
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "health" {
  security_group_id            = aws_security_group.sg["managed"].id
  referenced_security_group_id = aws_security_group.sg["dashboard"].id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "all" {
  for_each          = aws_security_group.sg
  security_group_id = each.value.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

output "vpc_id" { value = aws_vpc.this.id }
output "subnet_id" { value = aws_subnet.public.id }
output "dashboard_sg_id" { value = aws_security_group.sg["dashboard"].id }
output "managed_sg_id" { value = aws_security_group.sg["managed"].id }
