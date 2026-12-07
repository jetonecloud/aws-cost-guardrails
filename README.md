# aws-cost-guardrails

The cost alarms a startup should have before its first surprise AWS bill, as
plain Terraform modules.

- **Monthly budgets counted before credits**, so a company on AWS credits
  still gets alerts. Alerts at 50%, 80% and 100% of actual spend, and when the
  forecast crosses the limit.
- **Cost anomaly alerts** sent to SNS (and from there Slack, Teams or a pager)
  when spend on a service jumps by $100 or more.
- **Tagging**: a tag policy for `environment`, `owner` and `cost-center`, an
  opt-in SCP that requires tags, and cost allocation tag activation.
- **An alert topic that works.** Budgets silently drops alerts to a topic
  encrypted with the default AWS key. This one uses its own key.

It sends alerts. **It is not a spending cap** and stops nothing. For that, see
[clamper](https://github.com/jetonecloud/clamper).

## Getting started

You need Terraform or OpenTofu 1.7+ and credentials for the account. For an
organization, use the management account.

```sh
git clone https://github.com/jetonecloud/aws-cost-guardrails.git
cd aws-cost-guardrails/terraform/examples/single-account   # or examples/organization

cp terraform.tfvars.example terraform.tfvars
$EDITOR terraform.tfvars
terraform init && terraform apply
```

Then:

1. Confirm the subscription emails. AWS delivers nothing until you click.
2. If the apply fails on the anomaly monitor limit, AWS already made one. Put
   its ARN in `existing_anomaly_monitor_arns` and apply again.
3. For Slack or Teams, connect the `alerts_topic_arn` output to a channel in
   Amazon Q Developer in chat applications.
4. A day later, set `cost_allocation_tag_keys` and apply again.

## Modules

| Module | What it does |
|---|---|
| [`alerts-topic`](terraform/modules/alerts-topic) | SNS topic and KMS key that Budgets and anomaly detection can publish to. |
| [`budgets`](terraform/modules/budgets) | Monthly budgets: total, per account, per service, per tag. |
| [`anomaly-detection`](terraform/modules/anomaly-detection) | Anomaly monitors, SNS alerts and an email digest. |
| [`tagging`](terraform/modules/tagging) | Tag policy, require-tags SCP, cost allocation tags. |

Each module's README lists its inputs and outputs.

## Good to know

- It costs about $1 a month, for the KMS key. See [`docs/cost.md`](docs/cost.md).
- Alerts are hours behind spend, because AWS billing data is.
- A wrong filter is silent. A misspelled service name gives a budget that
  reads $0 forever, so check each new budget in the console after a day.

More in [`docs/limitations.md`](docs/limitations.md) and
[`docs/design.md`](docs/design.md).

## Development

No AWS credentials needed.

```sh
make check    # format, validate, test (add TF=tofu for OpenTofu)
make lint
make scan
```

## More

[CONTRIBUTING.md](CONTRIBUTING.md) · [SECURITY.md](SECURITY.md) ·
Apache-2.0, see [LICENSE](LICENSE).

Maintained by [Jet1](https://jetonecloud.com), a managed DevOps team.
[Book a 20-minute technical review](https://jetonecloud.com/book).
