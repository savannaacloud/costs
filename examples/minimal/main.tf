terraform {
  required_providers {
    sws = { source = "savannaacloud/sws", version = "~> 0.4" }
  }
}

# Smallest cost-tooling footprint: register one cost-allocation tag.
# Apply this first to verify auth + tag routing works.

resource "sws_tag" "env" {
  name = "costs-minimal-environment"
  config = jsonencode({
    key   = "Environment"
    value = "production"
  })
}

output "tag_id" { value = sws_tag.env.id }

# Then visit the enabled-list to flip it on for Cost Explorer:
#   https://savannaa.com/billing/cost-allocation
