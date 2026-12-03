# tagging

The three things that make tags useful for cost, in one module:

1. **An Organizations tag policy** that fixes each required key's casing
   and, where you say so, its allowed values. `Environment`, `env` and
   `environment` stop being three different keys in Cost Explorer.
2. **An opt-in service control policy** that refuses to create EC2
   instances, EBS volumes and RDS databases without the required tags.
3. **Cost allocation tag activation**, without which Budgets, Cost
   Explorer and anomaly monitors cannot filter by a tag at all.

```hcl
module "tagging" {
  source = "../../modules/tagging"

  required_tags = {
    environment   = { allowed_values = ["prod", "staging", "dev"], enforced_for = ["ec2:instance", "rds:db"] }
    owner         = {}
    "cost-center" = {}
  }
  tag_policy_target_ids = [data.aws_organizations_organization.this.roots[0].id]
}
```

Management account (or a delegated administrator for Organizations
policies). Enable the `TAG_POLICY` and `SERVICE_CONTROL_POLICY` policy
types on the root first; [startup-aws-baseline](https://github.com/jetonecloud/startup-aws-baseline)
does that by default.

## What a tag policy does not do

Read this before relying on one.

- **A tag policy never requires a tag to be present.** It only judges
  the tags that are there. An untagged instance is "compliant". That gap
  is what the require-tags SCP is for.
- **`enforced_for` only refuses non-compliant values** on resource types
  AWS supports for enforcement, and only for tagging operations. Without
  it, a tag policy is a report you read in the console.
- **The SCP checks presence, not value.** `aws:RequestTag/<key>` with
  `Null` asks "was this tag sent?"; the tag policy judges the value.
  Together they cover both.
- **The SCP breaks things that do not tag at create time.** Console
  wizards mostly do; some Terraform modules and CLIs do not. It is off by
  default. Attach it to a sandbox OU, watch CloudTrail for
  `AccessDenied`, then widen it.
- **SCPs do not apply to the management account** or to service-linked
  roles. An Auto Scaling group launching instances is not blocked; its
  launch template's tags are what count.
- **Cost allocation tags only see the future.** Activation is not
  retroactive, and AWS only lists a key after it has appeared in billing
  data (up to 24 hours after you first tag something).

Tag policies, SCPs and cost allocation tags cost nothing.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| cost\_allocation\_tag\_keys | Tag keys to activate as cost allocation tags, so Budgets, Cost Explorer and Cost Anomaly Detection can filter by them. Management (payer) account only. AWS only knows a key after a resource carrying it has appeared in billing data, which takes up to 24 hours; activating a key it has not seen fails the apply. Leave empty on the first apply, tag something, and add the keys a day later. | `list(string)` | `[]` | no |
| create\_tag\_policy | Create and attach an AWS Organizations tag policy. Management account (or a delegated administrator) only, and the TAG\_POLICY policy type must be enabled on the organization root. | `bool` | `true` | no |
| name\_prefix | Prefix for the tag policy and SCP names. | `string` | `"cost"` | no |
| require\_tags\_exempt\_principal\_arns | IAM principal ARN patterns the require-tags SCP does not apply to, e.g. a break-glass role: ["arn:aws:iam::\*:role/break-glass"]. Service-linked roles (Auto Scaling launching instances, for one) are never subject to SCPs and need no entry. | `list(string)` | `[]` | no |
| require\_tags\_on\_create | Create a service control policy that refuses to create the resources in require\_tags\_resources unless the request carries every required tag with require\_on\_create = true. Off by default: it breaks any tool, console flow or Terraform module that does not tag at create time. Turn it on for a sandbox OU first. | `bool` | `false` | no |
| require\_tags\_resources | What the require-tags SCP covers: groups of create actions and the resource ARNs they create, keyed by a short name. Only list actions that accept tags in the create request (aws:RequestTag); otherwise the SCP blocks the action outright. Each group becomes one statement per required tag. | `map(object({actions = list(string), resources = list(string)}))` | `{"ec2-instances": {"actions": ["ec2:RunInstances"], "resources": ["arn:aws:ec2:*:*:instance/*"]}, "ec2-volumes": {"actions": ["ec2:CreateVolume"], "resources": ["arn:aws:ec2:*:*:volume/*"]}, "rds": {"actions": ["rds:CreateDBInstance", "rds:CreateDBCluster"], "resources": ["arn:aws:rds:*:*:db:*", "arn:aws:rds:*:*:cluster:*"]}}` | no |
| required\_tags | The tags every team should use, keyed by tag key in the exact casing you want (the tag policy enforces that casing). allowed\_values: values the tag policy accepts; a trailing \* is a wildcard. Omit to accept any value. enforced\_for: resource types where a non-compliant value is refused at tagging time, e.g. ["ec2:instance", "ec2:volume", "rds:db"] or "\<service\>:ALL\_SUPPORTED". Omit to report non-compliance without refusing anything. require\_on\_create: whether the require-tags SCP (if enabled) refuses to create resources without this tag. | `map(object({allowed_values = optional(list(string)), enforced_for = optional(list(string), []), require_on_create = optional(bool, true)}))` | `{"environment": {"allowed_values": ["prod", "staging", "dev", "sandbox"]}, "owner": {}, "cost-center": {}}` | no |
| scp\_target\_ids | Organization root, OU or account IDs to attach the require-tags SCP to. Ignored unless require\_tags\_on\_create is true. Empty creates the SCP without attaching it. | `list(string)` | `[]` | no |
| tag\_policy\_target\_ids | Organization root, OU or account IDs to attach the tag policy to. Empty creates the policy without attaching it, which is a safe first apply. | `list(string)` | `[]` | no |
| tags | Tags applied to the policies this module creates. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| cost\_allocation\_tags | Tag keys activated as cost allocation tags by this module. |
| require\_tags\_scp\_id | ID of the require-tags SCP, or null if require\_tags\_on\_create is false. |
| require\_tags\_scp\_json | The require-tags SCP document, rendered even when the SCP is not created, so you can read it before turning it on. |
| tag\_policy\_id | ID of the tag policy, or null if create\_tag\_policy is false. |
| tag\_policy\_json | The tag policy document, for review in the plan. |
<!-- END_TF_DOCS -->
