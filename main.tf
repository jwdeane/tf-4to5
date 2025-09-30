variable "account_id" {
  type = string
}
variable "demo_name" {
  type = string
}
variable "zone_name" {
  type = string
}
data "cloudflare_zones" "this" {
  account = {
    id = var.account_id
  }
  name   = var.zone_name
  status = "active"
}
locals {
  zone_id = data.cloudflare_zones.this.result[0].id
}
resource "cloudflare_dns_record" "apex" {
  zone_id = local.zone_id
  type    = "AAAA"
  name    = "@"
  content = "100::"
  proxied = true
  ttl     = 1
}
resource "cloudflare_dns_record" "txt" {
  type    = "TXT"
  content = "\"hello world\""
  zone_id = local.zone_id
  name    = "@"
  ttl     = 1
}
resource "cloudflare_zero_trust_access_application" "staging_app" {
  name                      = "${var.demo_name} application"
  domain                    = var.zone_name
  type                      = "self_hosted"
  session_duration          = "24h"
  auto_redirect_to_identity = false
  policies                  = [{ id = cloudflare_zero_trust_access_policy.this.id }]
  account_id                = var.account_id
}
resource "cloudflare_zero_trust_access_policy" "this" {
  account_id = var.account_id
  name       = "Allow Cloudflarians"
  decision   = "allow"
  include    = [{ email_domain = { domain = "cloudflare.com" } }]
}
resource "cloudflare_workers_script" "this" {
  account_id  = var.account_id
  script_name = var.demo_name
  content     = file("worker.js")
  main_module = "worker.js"
}
resource "cloudflare_workers_route" "this" {
  zone_id = local.zone_id
  pattern = "${var.zone_name}/*"
  script  = cloudflare_workers_script.this.script_name
}
resource "cloudflare_zone_setting" "this_always_use_https" {
  zone_id    = local.zone_id
  setting_id = "always_use_https"
  value      = "on"
}
resource "cloudflare_zone_setting" "this_min_tls_version" {
  zone_id    = local.zone_id
  setting_id = "min_tls_version"
  value      = "1.2"
}
