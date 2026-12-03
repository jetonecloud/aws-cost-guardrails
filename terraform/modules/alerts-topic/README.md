# alerts-topic

One SNS topic that both AWS Budgets and Cost Anomaly Detection can
publish to, encrypted with a key they are allowed to use.

This is the part people get wrong by hand. An SNS topic encrypted with
the AWS managed key (`alias/aws/sns`) looks fine, accepts the
subscription, and then silently drops every budget alert, because that
key's policy cannot be edited to let `budgets.amazonaws.com` use it. This
module creates a customer managed key (about $1 a month) whose policy
allows exactly the two cost services, scoped to your account with
`aws:SourceAccount`.

```hcl
module "alerts" {
  source = "../../modules/alerts-topic"

  name            = "cost-alerts"
  email_addresses = ["founders@example.com"]
}
```

## Getting alerts into Slack or Teams

Create a channel configuration in **Amazon Q Developer in chat
applications** (formerly AWS Chatbot) and subscribe it to `topic_arn`.
It is set up once in the console because the Slack workspace has to be
authorized by a person; after that it formats budget and anomaly alerts
properly. A raw HTTPS webhook (`https_endpoints`) works for incident tools
that accept SNS confirmations.

## Caveats

- **Email subscribers must confirm.** AWS sends a confirmation link and
  delivers nothing until it is clicked. Check
  `pending_email_confirmations` and chase people.
- **Bring your own key** with `create_kms_key = false` and `kms_key_arn`.
  Its policy needs the statement in `main.tf`, or alerts vanish.
- **An unencrypted topic** (`create_kms_key = false`, no `kms_key_arn`) works
  and costs nothing. Alerts carry cost figures and account IDs, nothing
  more sensitive, so that is a fair choice. It is not the default.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| create\_kms\_key | Create a customer managed KMS key for the topic. The AWS managed key (alias/aws/sns) cannot be used: its key policy cannot be edited, so Budgets and Cost Anomaly Detection could not publish. A customer managed key costs about $1 a month. Set to false and leave kms\_key\_arn null for an unencrypted topic. | `bool` | `true` | no |
| email\_addresses | Email addresses to subscribe to the topic. Each recipient gets a confirmation email from AWS and receives nothing until they click it. Terraform cannot confirm on their behalf. | `list(string)` | `[]` | no |
| https\_endpoints | HTTPS endpoints to subscribe (an incident tool's webhook, for example). The endpoint must answer the SNS subscription confirmation request. For Slack or Microsoft Teams, use Amazon Q Developer in chat applications and point it at topic\_arn instead. | `list(string)` | `[]` | no |
| kms\_key\_arn | ARN of an existing customer managed KMS key to encrypt the topic with, instead of creating one. Its key policy must allow budgets.amazonaws.com and costalerts.amazonaws.com to use kms:GenerateDataKey\* and kms:Decrypt. Ignored when create\_kms\_key is true. | `string` | `null` | no |
| name | Name of the SNS topic, and the prefix for the KMS key alias. Budgets and Cost Anomaly Detection both publish to it. | `string` | `"cost-alerts"` | no |
| tags | Tags applied to every resource this module creates. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| kms\_key\_arn | ARN of the KMS key encrypting the topic, or null if the topic is unencrypted. |
| pending\_email\_confirmations | Email addresses subscribed to the topic. Each must click the confirmation link AWS sends before it receives anything. |
| topic\_arn | ARN of the SNS topic. Pass it to the budgets and anomaly-detection modules, and to an Amazon Q Developer in chat applications channel for Slack or Teams. |
| topic\_name | Name of the SNS topic. |
<!-- END_TF_DOCS -->
