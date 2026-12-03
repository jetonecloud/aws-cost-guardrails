# Design notes

Why the modules look the way they do. Each section is a decision that
someone will want to change, with the reason it is the default.

## Four modules, not one

Budgets and anomaly detection make sense in every account; the tag
policy and SCP only in the management account; the alert topic wherever
you want alerts to land. Separate modules let a team adopt the budgets
on Monday without asking who owns the organization. The examples wire
them together.

## Budgets count spend before credits

AWS Budgets counts credits by default. For a startup on AWS Activate or
a migration credit, that turns a $6,000 month into a $0 budget that never
fires. The bill arrives when the credits end, by which point the
architecture is set. `exclude_credits = true` makes the budget track what
the bill *would* be, which is the number that matters while there is still
time to change it. Refunds are excluded for the same reason: a one-off
refund should not mask a real increase.

If you are not on credits, the two settings give the same number.

## Forecast alert at 100 %, actual at 50/80/100 %

The forecasted alert is the early warning: it fires when AWS expects the
month to end over the limit, often a week or more before the actual
crosses it. The 50 % alert is a calendar check (if it fires on the 8th,
something changed). AWS allows five notifications per budget; the
defaults use four, leaving one for you.

## One topic, a customer managed key

Budgets and Cost Anomaly Detection publish as `budgets.amazonaws.com` and
`costalerts.amazonaws.com`. An SNS topic encrypted with the AWS managed
key (`alias/aws/sns`) cannot grant them access, because that key's policy
cannot be edited; the publish fails and nothing tells you. The topic
here uses a customer managed key whose policy allows exactly those two
services, conditioned on `aws:SourceAccount`. The topic policy does the
same and also refuses non-TLS publishes.

## Immediate anomaly alerts go to SNS; email is a digest

Cost Anomaly Detection only sends individual (immediate) alerts to SNS.
Email subscribers can only receive a daily or weekly summary. The module
creates one subscription of each kind you configure rather than forcing a
choice.

`sns_topic_arns` is a list of zero or one ARN rather than a string. When
the topic is created in the same apply, its ARN is unknown at plan time,
and Terraform cannot decide whether to create the subscription from an
unknown string. A list literal has a known length. The examples are
tested against exactly that case.

## Threshold: $100 of impact, alone

AWS's own default subscription requires 40 % *and* $100. For a startup
the dollar figure is the one that matters: a 15 % jump on a $3,000 EC2
bill is $450 and worth knowing about. `impact_threshold_percent` adds the
percentage condition back when the absolute alone gets noisy.

## A tag policy that reports first

A tag policy without `enforced_for` changes nothing for anyone; it makes
the compliance report in the console meaningful. That is the safe thing
to attach at the root on day one. Enforcement is per resource type,
because each one breaks something different when a value is refused.

## The SCP is one statement per tag per resource group

`Null` on `aws:RequestTag/<key>` asks "was this tag sent?". Putting
several keys in one `Null` block would deny only when *all* are missing,
so each key gets its own statement. Actions are grouped with the
resources they create, so that `ec2:RunInstances` requires tags on the
instance but not on the volumes it creates in the same call, which most
launch templates do not tag.

The SCP is off by default. Turning it on breaks anything that creates a
covered resource without tags: some Terraform modules, some CLIs, some
console flows. Attach it to a sandbox OU, watch CloudTrail for
`AccessDenied` with `explicit deny in a service control policy`, fix the
callers, then widen it.

## No Lambda, no custom code

Everything here is a native AWS feature configured by Terraform. There
is no function to patch, no runtime to upgrade and nothing that can fail
quietly at 3am except AWS's own services.
