---
name: Bug report
about: Something does not work as documented
title: ""
labels: bug
assignees: ""
---

## What happened

<!-- Include the actual error. If an AWS API call failed, the full error
message and the operation name. Redact account IDs and emails. -->

## What you expected

## Which part

- [ ] `alerts-topic` module
- [ ] `budgets` module
- [ ] `anomaly-detection` module
- [ ] `tagging` module (tag policy, require-tags SCP, cost allocation tags)
- [ ] An example — which one:
- [ ] Documentation
- [ ] CI

## Reproduction

<!-- A minimal tfvars diff is ideal. -->

## Environment

- Terraform or OpenTofu version:
- AWS provider version:
- Management account or member account?
- On AWS credits?

## Checked already

- [ ] This is not one of the documented limitations in
      [`docs/limitations.md`](../../docs/limitations.md)
