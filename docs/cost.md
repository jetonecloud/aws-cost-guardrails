# What it costs

Short version: about a dollar a month.

| Piece | Price | Notes |
|---|---|---|
| AWS Budgets | $0 | Budgets without actions are free. This kit creates no budget actions (AWS charges for those after the first two). |
| Cost Anomaly Detection | $0 | No charge for monitors or subscriptions. |
| SNS topic and deliveries | ~$0 | Email and HTTPS deliveries are billed per message; alert volumes are tens a month. |
| KMS customer managed key | ~$1.00/month | Plus fractions of a cent for API calls. Set `create_kms_key = false` to drop it and use an unencrypted topic. |
| Tag policies, SCPs | $0 | Part of AWS Organizations. |
| Cost allocation tags | $0 | |

Prices are list prices at the time of writing; check the AWS pricing
pages for your region before relying on them.

## What can make this wrong

- **Budget actions.** If you add actions to these budgets by hand, the
  third and later action-enabled budgets cost $0.10 per day each.
- **Chat delivery.** Amazon Q Developer in chat applications is free for
  notifications; some paid features of it are not.
- **Cost Explorer API calls.** Anything *you* build on top (dashboards,
  scripts) that calls the Cost Explorer API pays $0.01 per request. These
  modules make none at runtime.
