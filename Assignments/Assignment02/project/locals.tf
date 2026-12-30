data "http" "my_ip" {
  url = "https://icanhazip.com"
}

locals {
  my_ip       = "${chomp(data.http.my_ip.response_body)}/32"
  name_prefix = var.env_prefix

  common_tags = {
    Environment = var.env_prefix
    Project     = "Assignment-2"
    ManagedBy   = "Terraform"
  }

  backend_servers = var.backend_servers
}
