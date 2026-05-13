locals {
  prefix = var.prefix
}

# ── Plans (data sources — drive the README pricing table) ─────────────────
# data.sws_plan is read-only — it doesn't charge or create anything. We
# look up a handful of common plans here so the module's outputs include
# the live monthly price for documentation / cost-estimate tooling.

data "sws_plan" "all" {
  for_each = toset(var.plans_to_show)
  name     = each.value
}

# ── Cost Allocation Tags ──────────────────────────────────────────────────
# Register each tag-key/value pair as a cost-allocation tag. Once
# registered, applying the same key=value to any resource (via the
# typed `tags` attribute on sws_instance / sws_volume / sws_* OR via
# sws_tag for resources without a tags attribute) groups that resource's
# cost into the named bucket in Cost Explorer.
#
# Schema note: sws_tag uses the Tier-3 envelope:
#   name = "<prefix>-<tag-key>"
#   config = jsonencode({key, value})

resource "sws_tag" "allocation" {
  for_each = var.cost_allocation_tags

  name = "${local.prefix}-${lower(each.key)}"
  config = jsonencode({
    key   = each.key
    value = each.value
  })
}

# ── Billing, Cost Explorer, Cost Budgets, Pricing Calculator, Plans & Pricing
#
# All of these are console-only — they're observability over your bill,
# not infrastructure you provision. Each surface is API-backed so a
# future provider release can expose them as terraform resources (the
# closest analogs: AWS's `aws_budgets_budget`, `aws_ce_cost_category`).
# Until then, configure from the console:
#
#   Billing               https://savannaa.com/billing
#                         Master invoice view: current month, prior 12
#                         months, projected end-of-month total. Manage
#                         payment methods + receive invoice PDFs.
#
#   Cost Explorer         https://savannaa.com/billing/cost-explorer
#                         Per-service cost breakdown with time-series
#                         charts. Group by region / cost-allocation tag /
#                         resource. Compare month-over-month.
#
#   Cost Allocation       https://savannaa.com/billing/cost-allocation
#                         Enable the cost-allocation tags this terraform
#                         registers. Tags must be enabled here once
#                         before Cost Explorer can group by them.
#
#   Cost Budgets          https://savannaa.com/billing/budgets
#                         Set monthly $-spend caps per project / per
#                         service / per tag with email/slack alerts at
#                         50/75/90/100% thresholds.
#
#   Pricing Calculator    https://savannaa.com/pricing/calculator
#                         What-if estimator: build a hypothetical
#                         deployment and see the monthly cost before
#                         you `terraform apply`. Useful for budgeting
#                         + customer quotes.
#
#   Plans & Pricing       https://savannaa.com/pricing
#                         Public-facing plan catalog with hourly +
#                         monthly rates per region. Mirrored as
#                         data.sws_plan lookups (see above).
#
# Custom-period reports (export the last 90 days as CSV / PDF for your
# finance team) live under each of the above pages.
