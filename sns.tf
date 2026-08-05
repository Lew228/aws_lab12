# ============================================================
# Security alert SNS topic
# ============================================================

resource "aws_sns_topic" "security_alerts" {
  name = "security-alerts"

  tags = {
    Name        = "security-alerts"
    Environment = "lab"
    ManagedBy   = "Terraform"
  }
}

resource "aws_sns_topic_subscription" "security_alert_email" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = var.security_alert_email
}