resource "aws_subnet" "public" {
  vpc_id                  = var.vpc_id
  cidr_block              = var.subnet_cidr_block
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = true
  tags                    = merge(var.common_tags, { Name = "${var.env_prefix}-public-subnet" })
}

resource "aws_internet_gateway" "igw" {
  vpc_id = var.vpc_id
  tags   = merge(var.common_tags, { Name = "${var.env_prefix}-igw" })
}

resource "aws_default_route_table" "main" {
  default_route_table_id = var.default_route_table_id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = merge(var.common_tags, { Name = "${var.env_prefix}-main-rt" })
}
