# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project follows [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0] - 2026-12-03

Initial release.

### Added

- `alerts-topic` module: an SNS topic with a customer managed KMS key
  whose policy lets AWS Budgets and Cost Anomaly Detection publish,
  scoped with `aws:SourceAccount`; TLS-only topic policy; optional email
  and HTTPS subscriptions.
- `budgets` module: a monthly total budget plus optional per-account,
  per-service and per-tag budgets. Credits and refunds excluded by
  default. Alerts at 50/80/100 % actual and 100 % forecast to email
  and/or SNS. The plan fails if no one would be notified.
- `anomaly-detection` module: an AWS services monitor (or existing
  monitors), optional linked-account and tag monitors, immediate SNS
  alerts and a daily or weekly email digest, with a dollar threshold and
  an optional percentage threshold.
- `tagging` module: an Organizations tag policy fixing key casing and
  allowed values, an opt-in SCP requiring tags when creating EC2
  instances, EBS volumes and RDS databases, and cost allocation tag
  activation.
- `single-account` and `organization` examples.
- `terraform test` suites for every module and both examples, against
  mocked providers.
- CI: fmt, validate and test on Terraform and OpenTofu, tflint, yamllint,
  Trivy and Checkov.
