# Limitations

What this kit cannot do, mostly because AWS cannot. Each comes with the
workaround.

## Alerting

1. **Nothing here stops spend.** Budgets and anomaly detection send
   messages. *Workaround:* a person on the alert channel, or
   [clamper](https://github.com/jetonecloud/clamper) for resources you are
   willing to have stopped automatically.

2. **Alerts lag spend by hours.** AWS refreshes Budgets data up to three
   times a day, and Cost Anomaly Detection runs about three times a day on
   billing data that can be up to 24 hours old. *Workaround:* for
   resources that can burn money by the minute (GPU instances, large
   Auto Scaling groups), a CloudWatch alarm on the resource's own metric
   is faster than anything billing-based.

3. **Forecasts need history.** AWS produces no forecast for an account
   with less than about five weeks of data, so the forecast alert stays
   silent in a new account. The actual alerts still work.

4. **Anomaly detection needs about ten days per service** before it
   judges it, and it learns slow growth as normal. *Workaround:* the
   budgets, which judge against a number you chose.

5. **One AWS services monitor per account.** AWS has created one
   automatically for many accounts since 2023, and creating a second
   fails. *Workaround:* `create_service_monitor = false` and pass the
   existing ARN in `existing_monitor_arns`.

6. **Custom monitors cover at most 10 accounts or values each.** AWS's
   newer managed monitors that cover every linked account, tag or cost
   category in one monitor are not wrapped yet. *Workaround:* create one
   in the console and pass its ARN in `existing_monitor_arns`.

7. **Email subscribers must confirm.** Neither Terraform nor AWS can do
   it for them. Check `pending_email_confirmations`.

## Filters

8. **A filter that matches nothing is silent.** A misspelled service
   name, or a tag budget on a key that is not an activated cost
   allocation tag, gives a budget that reads $0 forever. *Workaround:*
   copy service names from Cost Explorer's Service filter, and look at
   every new budget after a day.

9. **Linked account budgets only work from the management account.**
   In a member account, the `LinkedAccount` filter has nothing to match.

## Tagging

10. **A tag policy never requires a tag to exist.** It only judges tags
    that are present. *Workaround:* the require-tags SCP.

11. **Tag policy enforcement covers some resource types only**, and only
    for tagging operations. See AWS's list of supported resource types for
    `enforced_for`; anything else is report-only.

12. **SCPs do not apply to the management account or to service-linked
    roles.** Resources created in the management account, or launched by
    Auto Scaling on your behalf, are not checked. Keep workloads out of
    the management account; tag launch templates.

13. **The SCP is limited to 5,120 characters.** With the default resource
    groups that fits roughly a dozen required tags. The module fails the
    plan before AWS would.

14. **The require-tags SCP only covers actions that accept tags in the
    create request.** Adding an action that does not support
    `aws:RequestTag` blocks it outright.

15. **Cost allocation tags are not retroactive**, and AWS only accepts a
    key after it has appeared in billing data (up to 24 hours after you
    first tag something). Activating an unseen key fails the apply.
    *Workaround:* leave `cost_allocation_tag_keys` empty on the first
    apply and add the keys a day later.
