# Costs — Savannaa Terraform Module

Module for the **Billing & Costs** surface on Savannaa. Honest split:

| Product | Surface | Status |
|---|---|---|
| **Cost Allocation** (tags) | `sws_tag` | ✅ Terraform-native. Module registers a default tag set (Environment / CostCenter / Owner / Project); reference these from any other resource's `tags = {…}` attribute to group its cost into the bucket. |
| **Plans & Pricing** (lookups) | `data.sws_plan` | ✅ Terraform-native (read-only). Exposes live hourly + monthly rates for the plans you care about. |
| **Billing** | https://savannaa.com/billing | 📋 Console-only — the master invoice view. |
| **Cost Explorer** | https://savannaa.com/billing/cost-explorer | 📋 Console-only — per-service breakdown, group-by tag/region/resource. |
| **Cost Budgets** | https://savannaa.com/billing/budgets | 📋 Console-only — set $-caps with email/slack alerts at 50/75/90/100% thresholds. |
| **Pricing Calculator** | https://savannaa.com/pricing/calculator | 📋 Console-only — what-if estimator. |
| **Plans & Pricing (catalog)** | https://savannaa.com/pricing | 📋 Public marketing page; mirrored via `data.sws_plan` lookups for IaC use. |

> Why the split? Billing surfaces are observability over your bill, not infrastructure you provision. The closest parallel is AWS: `aws_budgets_budget` exists, but `aws_costexplorer_anything` doesn't — you just look at the dashboard. Same here.

---

## Prerequisites

1. A Savannaa account → **API key** from https://savannaa.com/account/api-keys.
2. **terraform** ≥ 1.5 ([install](https://developer.hashicorp.com/terraform/install)).
3. (Optional) Finance team email for budget alerts — set up later in the Cost Budgets page.

---

## Step-by-step

### 1. Clone

```bash
git clone https://github.com/savannaacloud/costs.git
cd costs
```

### 2. Set credentials

```bash
export SWS_API_URL="https://savannaa.com"
export SWS_API_KEY="sws_..."           # https://savannaa.com/account/api-keys
```

### 3. Configure variables

```bash
cp terraform.tfvars.example terraform.tfvars
$EDITOR terraform.tfvars               # adjust cost-allocation tags to your org's conventions
```

The default set (Environment / CostCenter / Owner / Project) is the AWS-standard four. Add `Service`, `Tenant`, `Component` if you sell to multiple customers from a single account.

### 4. Initialise

```bash
terraform init
```

### 5. Preview

```bash
terraform plan
```

You should see:
* 1 × `sws_tag` per entry in `cost_allocation_tags` (4 by default)
* 5 × `data.sws_plan` lookups (reads, not creates)

### 6. Apply

```bash
terraform apply
```

~3 seconds. Tag registrations are cheap.

### 7. Enable the tags for Cost Explorer

This is the one console step you can't skip — Savannaa requires you to **opt in** each cost-allocation tag before it shows up as a groupable dimension (matches AWS's behaviour, prevents accidental PII leakage into cost reports):

```bash
terraform output -raw console_urls | jq -r '.cost_allocation'
# → https://savannaa.com/billing/cost-allocation
```

Open the URL, flip each tag's switch to **enabled**. Takes ~5 s.

### 8. Pull live pricing for budget planning

```bash
terraform output -json plan_prices | jq
# {
#   "m1.medium": {
#     "vcpus": 4,
#     "ram_mb": 8192,
#     "disk_gb": 80,
#     "hourly_price_ngn": 250,
#     "monthly_price_ngn": 180000
#   },
#   ...
# }
```

Feed those numbers into your own cost-estimation tooling, or read them out of `terraform output` from any module that wants a budget number.

### 9. Set a monthly budget

Cost Budgets is console-only today. After apply:

```bash
terraform output -raw console_urls | jq -r '.cost_budgets'
# → https://savannaa.com/billing/budgets
```

Open it, click **Create budget**, pick scope (project / service / tag), set $ amount, add alert thresholds. Savannaa emails the configured notification channel at 50 / 75 / 90 / 100% of the budget.

### 10. Reference the tags from other modules

In your compute module (or anywhere):

```hcl
resource "sws_instance" "web" {
  name        = "web-1"
  flavor_name = "m1.medium"
  image_name  = "Ubuntu 22.04 LTS"
  network_id  = var.network_id

  tags = {
    Environment = "production"
    CostCenter  = "engineering"
    Owner       = "platform-team"
    Project     = "savannaa-platform"
  }
}
```

The values must match the ones registered in `var.cost_allocation_tags`. Cost Explorer then groups this instance under the matching tag bucket.

### 11. Tear down

```bash
terraform destroy
```

~3 seconds. Tag registrations go away; historical cost data is retained per Savannaa's invoice policy (24 months by default).

---

## Layout

```
costs/
├── README.md                    ← you are here
├── versions.tf                  ← provider pin (sws ~> 0.4)
├── variables.tf                 ← cost_allocation_tags map, plans_to_show list
├── main.tf                      ← sws_tag loop + data.sws_plan loop + console refs
├── outputs.tf                   ← plan prices, tag ids, console URLs
├── terraform.tfvars.example     ← copy → terraform.tfvars and edit
├── .gitignore                   ← keeps state out of the repo
└── examples/
    └── minimal/                 ← one tag; smoke-test
```

---

## How Savannaa bills (so the dashboards make sense)

| Dimension | How it's counted |
|---|---|
| **Compute** | Per-second on the instance flavor (`m1.medium` etc) from launch to terminate. Stopped instances are still billed for attached volumes; not for vCPU. |
| **Block Storage** | Per-GiB-hour on the provisioned size of `sws_volume`. Snapshots billed on delta-from-base. |
| **Object Storage** | Per-GiB-month on bytes stored + per-request on GET/PUT/LIST. |
| **Managed Database** | Per-second on the underlying VM flavor + per-GiB-hour on the data volume + per-day on the backup_policy retention. |
| **Load Balancer** | Per-hour on the LB itself + per-GiB on data processed. |
| **Networking** | Floating IPs per-hour while idle (not while attached); egress per-GiB above the free tier (50 GiB/month included). |
| **Marketplace / Hosting** | Pass-through of the app's flavor + storage + bandwidth, plus a marketplace platform fee. |

Public per-product rate cards at https://savannaa.com/pricing.

---

## Common gotchas

* **Tag value mismatch hides resources** — Cost Explorer groups by **exact** match. `Environment = "Production"` and `Environment = "production"` are two separate buckets. Stick with lower-case in your conventions.
* **Tags missing from Cost Explorer** — they're not enabled yet. Open https://savannaa.com/billing/cost-allocation and flip each one's switch (step 7 above).
* **Budget alert not firing** — Notification channel might be unsubscribed. Check **Notifications → Channels** in the console to confirm at least one channel is active for the budget's project.
* **`data.sws_plan` returns null** — that plan isn't available in your region. Switch `var.region` or pick a different plan.

---

## Region toggle

```hcl
region = "ng-lagos-1"     # was "ng-abuja-1"
```

Pricing differs by region — `data.sws_plan` returns the correct per-region rate.

---

## Support

* Console: https://savannaa.com/billing
* Pricing catalog: https://savannaa.com/pricing
* Docs: https://savannaa.com/docs
* Issues with this module: https://github.com/savannaacloud/costs/issues
