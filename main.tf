# values set in terraform.tfvars
variable "account_id" { type = string }
variable "demo_name" { type = string }
variable "zone_name" { type = string }

data "cloudflare_zones" "this" {
  name   = var.zone_name
  status = "active"
}

locals {
  zone_id = data.cloudflare_zones.this.result[0].id
}

# DNS
resource "cloudflare_dns_record" "apex" {
  zone_id = local.zone_id
  type    = "AAAA"
  name    = "@"
  content = "100::"
  proxied = true
  ttl     = 1
}

resource "cloudflare_dns_record" "txt" {
  zone_id = local.zone_id
  name    = "@"
  type    = "TXT"
  content = "\"hello world\""
  ttl     = 3600
}

# Zone Settings
resource "cloudflare_zone_setting" "always_use_https" {
  zone_id    = local.zone_id
  setting_id = "always_use_https"
  value      = "on"
}

resource "cloudflare_zone_setting" "min_tls_version" {
  zone_id    = local.zone_id
  setting_id = "min_tls_version"
  value      = "1.2"
}

# Access Application
resource "cloudflare_zero_trust_access_application" "staging_app" {
  account_id                = var.account_id
  name                      = "${var.demo_name} application"
  domain                    = var.zone_name
  type                      = "self_hosted"
  session_duration          = "24h"
  auto_redirect_to_identity = false
  
  policies = [
    {
      id = cloudflare_zero_trust_access_policy.this.id
    }
  ]
}

# Access Policy
resource "cloudflare_zero_trust_access_policy" "this" {
  account_id = var.account_id
  name       = "Allow Cloudflarians"
  decision   = "allow"

  include = [
    {
      email_domain = {
        domain = "cloudflare.com"
      }
    }
  ]
}

# Worker Script
resource "cloudflare_workers_script" "this" {
  account_id  = var.account_id
  script_name = var.demo_name
  content     = file("worker.js")
}

# Worker Route
resource "cloudflare_workers_route" "this" {
  zone_id = local.zone_id
  pattern = "${var.zone_name}/*"
  script  = cloudflare_workers_script.this.script_name
}
