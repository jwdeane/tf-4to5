# values set in terraform.tfvars
variable "account_id" { type = string }
variable "demo_name" { type = string }
variable "zone_name" { type = string }

data "cloudflare_zones" "this" {
  filter {
    account_id = var.account_id
    name       = var.zone_name
    status     = "active"
  }
}

locals {
  zone_id = data.cloudflare_zones.this.zones[0].id
}

# DNS
resource "cloudflare_record" "apex" {
  zone_id = local.zone_id
  type    = "AAAA"
  name    = "@"
  content = "100::"
  proxied = true
}

resource "cloudflare_record" "txt" {
  zone_id = local.zone_id
  name    = "@"
  type    = "TXT"
  content = "\"hello world\""
}

# Zone Settings
resource "cloudflare_zone_settings_override" "this" {
  zone_id = local.zone_id

  settings {
    always_use_https = "on"
    min_tls_version  = "1.2"
  }
}

# Access Application
resource "cloudflare_access_application" "staging_app" {
  account_id                = var.account_id
  name                      = "${var.demo_name} application"
  domain                    = var.zone_name
  type                      = "self_hosted"
  session_duration          = "24h"
  auto_redirect_to_identity = false
  policies = [
    cloudflare_access_policy.this.id
  ]
}

# Access Policy
resource "cloudflare_access_policy" "this" {
  account_id = var.account_id
  name       = "Allow Cloudflarians"
  decision   = "allow"

  include {
    email_domain = ["cloudflare.com"]
  }
}

# Worker Script
resource "cloudflare_worker_script" "this" {
  account_id = var.account_id
  name       = var.demo_name
  content    = file("worker.js")
  module     = true
}

# Worker Route
resource "cloudflare_worker_route" "this" {
  zone_id     = local.zone_id
  pattern     = "${var.zone_name}/*"
  script_name = cloudflare_worker_script.this.name
}
