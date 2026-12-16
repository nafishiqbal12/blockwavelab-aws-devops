variable "aws_region" {
  description = "Region to deploy into"
  type        = string
  default     = "ap-south-1" # Mumbai, closest to Dhaka
}

variable "project" {
  description = "Name prefix for every resource"
  type        = string
  default     = "blockwavelab"
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "instance_type" {
  description = "Free tier eligible in most regions"
  type        = string
  default     = "t3.micro"
}

variable "admin_cidr" {
  description = "My public IP in CIDR form (x.x.x.x/32). Only this can reach Grafana."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && var.admin_cidr != "0.0.0.0/0"
    error_message = "admin_cidr must be a valid CIDR and must not be 0.0.0.0/0."
  }
}

variable "github_repo" {
  description = "owner/repo allowed to assume the deploy role through OIDC"
  type        = string
  default     = "nafishiqbal12/blockwavelab-aws-devops"
}

variable "create_github_oidc_provider" {
  description = "Set false if the account already has the GitHub OIDC provider"
  type        = bool
  default     = true
}
