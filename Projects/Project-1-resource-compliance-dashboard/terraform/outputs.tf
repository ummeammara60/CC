output "vpc_id" { value = module.network.vpc_id }
output "subnet_id" { value = module.network.subnet_id }
output "dashboard_sg_id" { value = module.network.dashboard_sg_id }
output "managed_sg_id" { value = module.network.managed_sg_id }
output "dashboard_public_ip" { value = module.compute.public_ips["dashboard"] }
output "instance_ids" { value = module.compute.ids }
