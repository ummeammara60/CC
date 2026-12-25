variable "project" { type = string }
variable "instances" { type = map(string) }
variable "tags" { type = map(string) }
variable "subnet_id" { type = string }
variable "key_name" { type = string }
variable "sg_ids" { type = map(string) }

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_iam_role" "dashboard" {
  name = "${var.project}-reader"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "sts:AssumeRole", Principal = { Service = "ec2.amazonaws.com" } }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "read" {
  role = aws_iam_role.dashboard.id
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = ["ec2:DescribeInstances", "ec2:DescribeSecurityGroups"], Resource = "*" }]
  })
}

resource "aws_iam_instance_profile" "dashboard" {
  name = "${var.project}-reader"
  role = aws_iam_role.dashboard.name
}

resource "aws_instance" "this" {
  for_each               = var.instances
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro"
  subnet_id              = var.subnet_id
  key_name               = var.key_name
  vpc_security_group_ids = [var.sg_ids[each.value]]
  iam_instance_profile   = each.value == "dashboard" ? aws_iam_instance_profile.dashboard.name : null
  user_data              = "#!/bin/sh\ncommand -v python3 || (apt-get update && apt-get install -y python3)\n"
  tags                   = merge(var.tags, { Name = "${var.project}-${each.key}", Role = each.value })
  volume_tags            = var.tags

  lifecycle {
    ignore_changes = [ami]
  }
}

output "ids" { value = { for k, v in aws_instance.this : k => v.id } }
output "public_ips" { value = { for k, v in aws_instance.this : k => v.public_ip } }
