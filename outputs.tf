output "plan_prices" {
  description = <<-EOT
    Map of plan-name → spec (vcpus, ram, hourly + monthly price). Drives
    the README pricing table and is consumable for cost-estimation
    tooling.
  EOT
  value = {
    for k, p in data.sws_plan.all : k => {
      vcpus            = try(p.vcpus, null)
      ram_mb           = try(p.ram_mb, null)
      disk_gb          = try(p.disk_gb, null)
      hourly_price_ngn = try(p.hourly_price_ngn, null)
      monthly_price_ngn = try(p.monthly_price_ngn, null)
    }
  }
}

output "cost_allocation_tag_ids" {
  description = "Map of tag-key → registered tag id. Use these from other modules' resources."
  value       = { for k, v in sws_tag.allocation : k => v.id }
}

output "console_urls" {
  description = "Open one of these to drive the cost workflow after apply."
  value = {
    billing             = "https://savannaa.com/billing"
    cost_explorer       = "https://savannaa.com/billing/cost-explorer"
    cost_allocation     = "https://savannaa.com/billing/cost-allocation"
    cost_budgets        = "https://savannaa.com/billing/budgets"
    pricing_calculator  = "https://savannaa.com/pricing/calculator"
    plans_and_pricing   = "https://savannaa.com/pricing"
  }
}
