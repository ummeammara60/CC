data "http" "my_ip" {
  url = "https://checkip.amazonaws.com"
}

locals {
  my_ip = var.my_ip != "" ? var.my_ip : chomp(data.http.my_ip.response_body)
}

resource "terraform_data" "ansible" {
  depends_on       = [module.network, module.compute]
  triggers_replace = module.compute.ids

  provisioner "local-exec" {
    command = "${path.module}/../scripts/configure.sh ${module.compute.public_ips["dashboard"]}"
  }
}

output "dashboard_url" {
  value = "http://${module.compute.public_ips["dashboard"]}"
}
