# aws-cost-guardrails

The cost alarms a startup should have before its first surprise AWS bill,
as Terraform you can read in an afternoon.

- **Monthly budgets counted before credits.** AWS Budgets includes
  credits by default, so a company on AWS Activate credits has a budget
  that reads $0 every month and never fires. These budgets track gross
  usage, alert at 50 %, 80 % and 100 %, and warn when the *forecast*
  crosses the line.
- **Cost anomaly alerts** that reach a person the same day: an immediate
  alert to SNS (and from there Slack, Teams or a pager) when spend on a
  service jumps by $100 or more, plus a daily email digest if you want one.
- **A tag policy** that makes `environment`, `owner` and `cost-center`
  mean one thing across every account, an **opt-in SCP** that refuses to
  create untagged instances, volumes and databases, and **cost allocation
  tag activation**, without which no budget or report can split spend by
  tag.
- **One alert topic both services can actually publish to.** Encrypt an
  SNS topic with the default AWS key and budget alerts are dropped without
  an error. This one uses a key they are allowed to use.

It's open source (Apache-2.0), it runs with your credentials in your
accounts, and it is tested with Terraform and OpenTofu.

## What this is, and what it is not

It **is** the alerting and attribution layer: who hears about spend,
how fast, and whether the bill can be split by team and environment.
Plain Terraform modules, no wrapper, no Lambda, no dependency on anything
but the AWS provider.

It is **not a spending cap.** Nothing here stops a resource. AWS has no
hard limit on spend; budgets and anomaly detection send messages. If you
need spend to stop, [clamper](https://github.com/jetonecloud/clamper)
does that, within limits its README spells out. It is also not a FinOps
platform: no dashboards, no rightsizing, no commitment planning. Cost
Explorer is already free and already in your account.

## Getting started

Prerequisites: Terraform ≥ 1.7 or OpenTofu ≥ 1.7, and credentials for the
account you are guarding. For an organization, that is the **management
(payer) account**, with the `TAG_POLICY` and `SERVICE_CONTROL_POLICY`
policy types enabled on the root
([startup-aws-baseline](https://github.com/jetonecloud/startup-aws-baseline)
enables both).

**One account:**

```sh
git clone https://github.com/jetonecloud/aws-cost-guardrails.git
cd aws-cost-guardrails/terraform/examples/single-account

cp terraform.tfvars.example terraform.tfvars
$EDITOR terraform.tfvars          # limit, who gets alerts

terraform init
terraform apply
```

**A whole organization**, from the management account:

```sh
cd aws-cost-guardrails/terraform/examples/organization
cp terraform.tfvars.example terraform.tfvars
$EDITOR terraform.tfvars          # org limit, per-account limits, required tags
terraform init && terraform apply
```

Then, in this order:

1. **Confirm the subscription emails.** AWS sends each address a link
   and delivers nothing until it is clicked.
2. **If the apply fails on the anomaly monitor limit**, AWS already made
   one for you. Run
   `aws ce get-anomaly-monitors --query 'AnomalyMonitors[].[MonitorName,MonitorArn]'`,
   put the ARN in `existing_anomaly_monitor_arns`, and apply again.
3. **For Slack or Teams**, connect the `alerts_topic_arn` output to a
   channel in Amazon Q Developer in chat applications (formerly AWS
   Chatbot). That step is a console click because a person has to
   authorize the workspace.
4. **A day later**, once tagged resources show up in billing data, set
   `cost_allocation_tag_keys` and apply again. Until then AWS rejects the
   keys.

## Modules

| Module | Runs in | What it does |
|---|---|---|
| [`alerts-topic`](terraform/modules/alerts-topic) | any account | SNS topic and KMS key that Budgets and Cost Anomaly Detection can both publish to. |
| [`budgets`](terraform/modules/budgets) | each account, or management | Monthly cost budgets: total, per account, per service, per tag. Credits excluded by default. |
| [`anomaly-detection`](terraform/modules/anomaly-detection) | each account, or management | Services monitor, optional account and tag monitors, immediate SNS alerts and an email digest. |
| [`tagging`](terraform/modules/tagging) | management | Tag policy, opt-in require-tags SCP, cost allocation tag activation. |

Each module's README has its inputs, outputs and the AWS caveats that
matter for it.

## Defaults, and why

| Setting | Default | Why |
|---|---|---|
| `exclude_credits` | `true` | Credits hide real spend. You want to know what the bill will be when they end. |
| Budget alerts | 50 %, 80 %, 100 % actual; 100 % forecast | Forecast gives a week or two of warning; actual confirms it. |
| Anomaly threshold | $100 total impact | Catches a forgotten GPU instance in hours without paging anyone over a $3 blip. |
| Anomaly delivery | Immediate to SNS | Email from Cost Anomaly Detection can only be a daily or weekly digest. |
| Tag policy | `environment` (prod/staging/dev/sandbox), `owner`, `cost-center` | Enough to split the bill by environment and team. Reports only until you set `enforced_for`. |
| Require-tags SCP | off | It breaks every tool that does not tag at create time. Turn it on per OU. |
| KMS key for the topic | created | The AWS managed SNS key silently blocks Budgets. ~$1/month. |

## What it costs

| Piece | Monthly |
|---|---|
| AWS Budgets (no budget actions) | $0 |
| Cost Anomaly Detection | $0 |
| Tag policies, SCPs, cost allocation tags | $0 |
| KMS key for the alert topic | ~$1 |
| SNS deliveries | Rounds to $0 at alert volumes |

So about a dollar a month. Details in [`docs/cost.md`](docs/cost.md).

## The limitations you need to know

- **Alerts are hours behind spend.** Budgets data refreshes up to three
  times a day; anomaly detection runs about three times a day on data
  that itself lags by up to 24 hours. A runaway resource can run for a
  day before anyone hears about it. That is AWS, not this kit.
- **Anomaly detection learns your habits**, including slow growth, which
  it will never flag. Budgets catch that; that is why you want both.
- **A tag policy never requires a tag.** It only judges tags that exist.
  Requiring one at create time is the SCP's job, and SCPs never apply to
  the management account or to service-linked roles.
- **A wrong filter is silent.** A misspelled service name or an
  unactivated tag key makes a budget that reads $0 forever, without an
  error. Look at each new budget in the console after a day.

The full list, with workarounds, is in
[`docs/limitations.md`](docs/limitations.md). The reasoning behind the
design is in [`docs/design.md`](docs/design.md).

## Development

Nothing here needs AWS credentials.

```sh
make check            # fmt-check, validate, terraform test (modules and examples)
make check TF=tofu    # the same with OpenTofu
make lint             # tflint, yamllint
make scan             # trivy, checkov
make docs             # regenerate module input/output tables
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the rules.

## Who maintains this

[Jet1](https://jetonecloud.com) is a managed DevOps team: we run
deploys, AWS and on-call for startups under an SLA. These are the cost
alarms we set up first in every account we take on. If you would rather
have someone set them up and answer them, [book a 20-minute technical
review](https://jetonecloud.com/book).

## License

Apache-2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
