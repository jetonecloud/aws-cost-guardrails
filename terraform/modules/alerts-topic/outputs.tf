output "topic_arn" {
  description = "ARN of the SNS topic. Pass it to the budgets and anomaly-detection modules, and to an Amazon Q Developer in chat applications channel for Slack or Teams."
  value       = aws_sns_topic.this.arn
}

output "topic_name" {
  description = "Name of the SNS topic."
  value       = aws_sns_topic.this.name
}

output "kms_key_arn" {
  description = "ARN of the KMS key encrypting the topic, or null if the topic is unencrypted."
  value       = local.kms_key_arn
}

output "pending_email_confirmations" {
  description = "Email addresses subscribed to the topic. Each must click the confirmation link AWS sends before it receives anything."
  value       = var.email_addresses
}
