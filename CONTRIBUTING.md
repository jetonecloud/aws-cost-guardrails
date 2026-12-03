# Contributing

Thanks for considering a contribution. This kit decides whether a
company hears about a runaway bill in hours or in a month, and it writes
organization policies that can block resource creation. Please weigh
changes accordingly.

## Ground rules

- **Never make an alert quieter by default.** Credits stay excluded,
  the forecast alert stays on, the plan keeps failing when nobody would
  be notified. A quieter setting goes behind a variable whose
  description says what you stop hearing about. `terraform test` asserts
  the defaults.

- **Never make the require-tags SCP stricter by default.** It is opt-in
  because it breaks things. New resource groups go in as suggestions in
  the docs, not into the default.

- **Never add a fixed monthly cost by default.** State any cost in the
  variable description and in `docs/cost.md`.

- **Check AWS documentation, don't rely on memory.** Which filters
  Budgets accepts, which resource types tag policies can enforce, which
  actions support `aws:RequestTag`: link the AWS page in the PR. Several
  decisions here exist because the obvious assumption was wrong.

- **Be honest about limits.** If AWS cannot do something, say so in the
  module README and `docs/limitations.md`, with the workaround.

- **Explain every wildcard and every skip.** A `Resource: "*"` needs a
  comment saying why. So does every `.trivyignore` entry and every
  Checkov skip.

- **Keep modules standalone.** Plain Terraform, the AWS provider only, no
  Lambda, copyable into another repo.

## Development

Nothing below needs AWS credentials.

```sh
make fmt              # format
make check            # fmt-check, validate, terraform test (modules and examples)
make check TF=tofu    # the same with OpenTofu
make lint             # tflint, yamllint
make scan             # trivy, checkov
make docs             # regenerate module input/output tables (terraform-docs)
```

Every module and example has a `tests/` directory with `terraform test`
files against `mock_provider`. Add an assertion for anything you add.

## Pull requests

1. **One concern per PR.** The module split is a good guide.
2. **Update the docs in the same PR**: the module README, and `docs/` if
   a decision or limit changed.
3. **Add or update a test.**
4. **Say what you tested against**: `make check`, and whether you applied
   it to a real account.
5. **CI must pass.** `validate.yml` needs no AWS credentials and never
   will.

### Commit messages

[Conventional Commits](https://www.conventionalcommits.org/):
`feat:`, `fix:`, `docs:`, `test:`, `ci:`, `chore:`. Say what changed and
why. The why matters more here.

## Good first contributions

- **Managed anomaly monitors** for every linked account, tag or cost
  category, now that AWS offers them, behind a variable.
- **Usage budgets** (hours of a given instance type, GB of data transfer)
  for the cases where dollars lag too far behind.
- **A Savings Plans / Reserved Instance utilization budget**, so unused
  commitments raise an alert.
- **An example** that sends alerts to Slack through Amazon Q Developer in
  chat applications with `aws_chatbot_slack_channel_configuration`.

## Reporting bugs vs. security issues

Regular bugs: open a GitHub issue.

Security issues, such as a topic policy that lets another account publish
or an SCP that silently fails to apply: see [SECURITY.md](SECURITY.md).
Please do not open a public issue.
