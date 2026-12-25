locals {
  tags = {
    Project     = var.project
    Environment = var.environment
    Owner       = var.owner
    ManagedBy   = "terraform"
  }
  instances = merge(
    { dashboard = "dashboard" },
    { for i in range(var.managed_count) : "managed-${i + 1}" => "managed" }
  )
}
