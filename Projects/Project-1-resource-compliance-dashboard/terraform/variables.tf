variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "project" {
  type    = string
  default = "cc-project1"
}

variable "environment" {
  type    = string
  default = "dev"
  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be dev, test or prod."
  }
}

variable "owner" {
  type    = string
  default = "ummeammara"
}

variable "managed_count" {
  type    = number
  default = 2
  validation {
    condition     = var.managed_count == 2
    error_message = "This project needs exactly 2 managed instances."
  }
}

variable "my_ip" {
  type    = string
  default = ""
}

variable "public_key_path" {
  type    = string
  default = "~/.ssh/cc_project1.pub"
}
