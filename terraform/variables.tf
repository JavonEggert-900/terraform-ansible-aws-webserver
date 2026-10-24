variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "Prefix for resource names (lowercase letters, numbers, hyphens)"
  type        = string
  default     = "tc3-hello-world"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "my_ip_cidr" {
  description = "Your public IP with /32, allowed to SSH in. Example: 203.0.113.10/32"
  type        = string
}

variable "public_key_path" {
  description = "Path to your SSH public key"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "private_key_path" {
  description = "Path to your SSH private key (only written to the local Ansible inventory)"
  type        = string
  default     = "~/.ssh/id_ed25519"
}
