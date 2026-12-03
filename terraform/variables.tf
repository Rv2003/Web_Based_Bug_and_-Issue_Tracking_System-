# ──────────────────────────────────────────────
#  Input Variables
# ──────────────────────────────────────────────

variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "ap-southeast-2"
}

variable "app_name" {
  description = "Application name used for naming and tagging resources"
  type        = string
  default     = "task-tracker"
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "instance_type" {
  description = "EC2 instance type (t3.micro is free-tier eligible in ap-southeast-2)"
  type        = string
  default     = "t3.micro"
}

variable "public_key_path" {
  description = "Path to your local SSH public key"
  type        = string
  default     = "~/.ssh/task_tracker_key.pub"
}
