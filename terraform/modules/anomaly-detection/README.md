# anomaly-detection

AWS Cost Anomaly Detection monitors, with immediate alerts to SNS and a
daily or weekly email digest.

Budgets tell you about the month. Anomaly detection tells you that
Tuesday's spend on one service is not what it usually is, which is how
you find the GPU instance somebody forgot or the NAT gateway pushing a
backup over the internet before the month is over.

```hcl
module "anomalies" {
  source = "../../modules/anomaly-detection"

  sns_topic_arns       = [module.alerts.topic_arn]
  impact_threshold_usd = 100
}
```

## The monitor AWS may already have made for you

Since 2023, AWS has set up an AWS services monitor and a daily email
subscription for new Cost Explorer users automatically. AWS allows one
AWS services monitor per account, so if yours has one, `apply` fails on
the limit. Either delete it in the console, or keep it and attach this
module's alerts to it:

```sh
aws ce get-anomaly-monitors --query 'AnomalyMonitors[].[MonitorName,MonitorArn,MonitorDimension]' --output table
```

```hcl
create_service_monitor = false
existing_monitor_arns  = ["arn:aws:ce::111111111111:anomalymonitor/..."]
```

## Caveats

- **It is a model, not a rule.** It needs about ten days of history for a
  service before it judges it, and it learns your patterns, including
  slow, steady growth, which it will never call an anomaly. Budgets catch
  that.
- **Detection runs about three times a day** on Cost Explorer data, which
  itself lags usage by up to 24 hours.
- **Immediate alerts go to SNS only.** Email is a daily or weekly digest;
  that is an AWS rule, not a choice of this module.
- **Custom monitors cover up to 10 accounts or tag values each.** AWS's
  newer managed monitors that cover every linked account, tag or cost
  category in one monitor are not wrapped here yet; create one in the
  console and pass its ARN in `existing_monitor_arns`.

Cost Anomaly Detection has no charge of its own. SNS delivery is
billed at normal SNS rates, which for alert volumes rounds to zero.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| create\_service\_monitor | Create an AWS services monitor, which watches every service in the account (or, from the management account, the organization) without any list to keep up to date. AWS allows one per account and has created one automatically for many accounts since 2023; if yours has one, set this to false and pass its ARN in existing\_monitor\_arns, or the apply fails on the limit. | `bool` | `true` | no |
| email\_addresses | Email addresses for a digest of anomalies (at most 10). Email is only available as a daily or weekly summary; use sns\_topic\_arns for anything that should wake someone up. | `list(string)` | `[]` | no |
| email\_frequency | How often the email digest goes out: DAILY or WEEKLY. | `string` | `"DAILY"` | no |
| existing\_monitor\_arns | ARNs of monitors created outside this module (for example the one AWS created for you) to attach this module's alert subscriptions to. | `list(string)` | `[]` | no |
| impact\_threshold\_percent | Optional second condition: the anomaly must also be at least this percent above expected spend. Leave null to alert on the dollar threshold alone. AWS's own default subscription uses 40 and $100 together. | `number` | `null` | no |
| impact\_threshold\_usd | Alert when an anomaly's total cost impact reaches this many USD. Smaller anomalies are still recorded in the console; they just do not notify anyone. $100 catches a forgotten GPU instance in under a day without paging anyone about a $3 blip. | `number` | `100` | no |
| linked\_account\_monitors | Custom monitors that watch specific member accounts, keyed by a short name. Each list holds up to 10 account IDs. Management account only. Useful to give a noisy sandbox account its own baseline so it does not mask production. | `map(list(string))` | `{}` | no |
| name\_prefix | Prefix for monitor and subscription names. | `string` | `"cost"` | no |
| sns\_topic\_arns | SNS topic for immediate alerts, sent as soon as an anomaly is detected, as a list of zero or one ARN. A list rather than a string so the plan works when the topic is created in the same apply: its ARN is unknown until then, but the list's length is not. Cost Anomaly Detection only sends immediate alerts to SNS, never straight to email. | `list(string)` | `[]` | no |
| tag\_monitors | Custom monitors that watch the spend carrying one cost allocation tag key, limited to the listed values, keyed by a short name. The key must be an activated cost allocation tag. | `map(object({tag_key = string, tag_values = list(string)}))` | `{}` | no |
| tags | Tags applied to every monitor and subscription. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| monitor\_arns | ARNs of every monitor the subscriptions cover: the services monitor (if created), existing monitors passed in, and the custom monitors. |
| service\_monitor\_arn | ARN of the AWS services monitor this module created, or null if create\_service\_monitor is false. |
| subscription\_arns | Alert subscription ARNs keyed by kind: immediate (SNS) and digest (email). |
<!-- END_TF_DOCS -->
