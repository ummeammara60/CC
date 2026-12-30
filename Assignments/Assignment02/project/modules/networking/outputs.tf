output "vpc_id" { value = var.vpc_id }
output "subnet_id" { value = aws_subnet.public.id }
output "igw_id" { value = aws_internet_gateway.igw.id }
output "route_table_id" { value = aws_default_route_table.main.id }
