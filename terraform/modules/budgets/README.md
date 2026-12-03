# budgets

Monthly AWS Budgets with alerts at 50 %, 80 % and 100 % of actual spend
and at 100 % of the forecast, **counted before credits**.

That last part is why this module exists. AWS Budgets includes credits by
default, so a startup on AWS Activate credits has a budget that reads $0
every month, never fires, and the first anyone hears of the real spend is
the month the credits run out. `exclude_credits = true` (the default)
budgets the gross usage instead.

```hcl
module "budgets" {
  source = "../../modules/budgets"

  monthly_limit_usd = 2000
  sns_topic_arn     = module.alerts.topic_arn

  service_budgets = {
    ec2 = { service = "Amazon Elastic Compute Cloud - Compute", monthly_limit_usd = 800 }
  }
}
```

Run it in each account for that account's bill, or once in the
management account with `linked_account_budgets` for every account at
once (only the management account can filter by linked account).

## Caveats

- **Budgets are not a cap.** They send a message. Nothing stops. If you
  need spend to stop, see [clamper](https://github.com/jetonecloud/clamper).
- **Hours, not minutes.** AWS refreshes Budgets data up to three times a
  day. A runaway instance can cost a day of spend before the first alert.
  Cost Anomaly Detection (the `anomaly-detection` module) is the faster
  signal for that case; budgets are for the month.
- **Forecast alerts need history.** AWS does not forecast for an account
  with less than about five weeks of billing data.
- **Wrong filter, silent $0.** A misspelled service name or an
  unactivated tag matches nothing, and the budget sits at $0 forever
  without error. Check each new budget in the console after a day.
- **Overlap is fine.** A service or account budget overlaps the total.
  Each alerts on its own limit.

Budgets without actions cost nothing. This module creates no budget
actions.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| monthly\_limit\_usd | The monthly limit for the whole account, in USD. Run in the management account, this is the whole organization's bill. | `number` | n/a | yes |
| email\_addresses | Email addresses AWS Budgets sends alerts to directly (no confirmation step). AWS allows at most 10 per notification. Prefer sns\_topic\_arn for anything beyond a couple of people. | `list(string)` | `[]` | no |
| exclude\_credits | Track spend before AWS credits are applied. Default true: a startup on AWS Activate credits otherwise sees a $0 bill, gets no alert, and finds out what it really spends the month the credits run out. Set false to budget what you are actually invoiced. | `bool` | `true` | no |
| exclude\_refunds | Leave refunds out of the tracked spend, so a one-off refund does not hide a real increase. Default true. | `bool` | `true` | no |
| linked\_account\_budgets | Extra monthly budgets, one per member account, keyed by a short name used in the budget name. Only works from the management (payer) account; in a member account the LinkedAccount filter has nothing to match. | `map(object({account_id = string, monthly_limit_usd = number}))` | `{}` | no |
| name\_prefix | Prefix for every budget name. Budget names are unique per account, so use a different prefix if two copies of this module run in one account. | `string` | `"cost"` | no |
| service\_budgets | Extra monthly budgets for one service each, keyed by a short name. service is the name exactly as Cost Explorer shows it, e.g. "Amazon Elastic Compute Cloud - Compute", "Amazon Relational Database Service", "Amazon Bedrock". A misspelled name matches nothing and the budget silently stays at $0. | `map(object({service = string, monthly_limit_usd = number}))` | `{}` | no |
| sns\_topic\_arn | SNS topic to publish alerts to, typically the alerts-topic module's topic\_arn. The topic policy must let budgets.amazonaws.com publish, and an encrypted topic's key must let it use the key. | `string` | `null` | no |
| tag\_budgets | Extra monthly budgets for one tag value each (one team, one environment), keyed by a short name. The tag key must be an activated cost allocation tag (see the tagging module); until it is, the budget matches nothing and stays at $0. | `map(object({tag_key = string, tag_value = string, monthly_limit_usd = number}))` | `{}` | no |
| tags | Tags applied to every budget. | `map(string)` | `{}` | no |
| thresholds | When to alert, as a percentage of each budget's limit. type is ACTUAL (spend so far this month) or FORECASTED (where AWS predicts the month will end). AWS allows at most five notifications per budget. FORECASTED needs about five weeks of billing history before AWS produces a forecast, so a new account gets only ACTUAL alerts at first. | `list(object({percent = number, type = string}))` | `[{"percent": 50, "type": "ACTUAL"}, {"percent": 80, "type": "ACTUAL"}, {"percent": 100, "type": "ACTUAL"}, {"percent": 100, "type": "FORECASTED"}]` | no |

## Outputs

| Name | Description |
|------|-------------|
| budget\_arns | Budget ARNs, keyed like budget\_names. |
| budget\_names | Budget names, keyed the same way as the inputs: total, account-\<key\>, service-\<key\>, tag-\<key\>. |
| credits\_excluded | Whether the budgets track spend before AWS credits. If false and the account runs on credits, the budgets will read close to $0. |
| monthly\_limits\_usd | The monthly limit of each budget in USD, keyed like budget\_names. The sum is not meaningful: the account and service budgets overlap the total. |
<!-- END_TF_DOCS -->
