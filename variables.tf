variable "aws_region" {
  default = "us-east-1"
}

variable "security_alert_email" {
  description = "Email address that receives SOAR security alerts"
  type        = string
}