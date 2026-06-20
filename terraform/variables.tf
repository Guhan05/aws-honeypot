variable "aws_region" {
  default = "us-east-1"
}

variable "alert_email" {
  description = "Your email for attack alerts"
  type        = string
  default     = "your@email.com"
}

variable "key_pair_name" {
  description = "AWS key pair name"
  type        = string
  default     = "honeypot-key"
}