variable "prefix" {
  description = "Prefix for every resource name so multiple environments coexist."
  type        = string
  default     = "costs"
}

variable "region" {
  description = "Savannaa region: ng-abuja-1 or ng-lagos-1."
  type        = string
  default     = "ng-abuja-1"
}

# ── Cost Allocation Tags ───────────────────────────────────────────────────
# These tags propagate to every resource you tag with them, and Cost
# Explorer + Cost Allocation reports group costs by them. Conventional
# defaults: Environment, CostCenter, Owner, Project.

variable "cost_allocation_tags" {
  description = <<-EOT
    Map of tag-key → tag-value to register as cost-allocation tags.
    These become groupable dimensions in Cost Explorer. Once registered,
    apply the same key/value pairs to any resource you want included
    in that cost bucket (via `tags = { Environment = "production" }` on
    most sws_* resources, or `sws_tag` for resources that don't have a
    typed tags attribute).
  EOT
  type = map(string)
  default = {
    Environment = "production"
    CostCenter  = "engineering"
    Owner       = "platform-team"
    Project     = "savannaa-platform"
  }
}

# ── Plans the module looks up for the README's pricing table ───────────────

variable "plans_to_show" {
  description = "Plans whose pricing is exposed via outputs for documentation."
  type        = list(string)
  default     = ["m1.small", "m1.medium", "m1.large", "r1.medium", "c1.large"]
}
