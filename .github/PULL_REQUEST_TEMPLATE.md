## What this changes

<!-- One or two sentences. The "why" matters more than the "what". -->

## Why

<!-- For a policy, Budgets or Cost Anomaly Detection change, link the AWS
documentation page. Several decisions here exist because the obvious
assumption was wrong. -->

## Checklist

- [ ] No alert silenced or loosened by default (credits stay excluded,
      the forecast alert stays on, the require-tags SCP stays opt-in)
- [ ] No new fixed monthly cost on by default; if there is one, it is
      stated in the variable description and `docs/cost.md`
- [ ] Any new `Resource: "*"` has a comment saying why
- [ ] Any new `.trivyignore` entry or Checkov skip carries its reason
- [ ] Docs updated in this PR (module README, `docs/` if a decision changed)
- [ ] A `terraform test` assertion covers it

## What I tested

- [ ] `make check`
- [ ] `make check TF=tofu`
- [ ] `make lint` / `make scan`
- [ ] Applied in a real account — which modules:
