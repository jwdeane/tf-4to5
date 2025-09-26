# Terraform v4 to v5 migration

A walkthrough on migrating Cloudflare resources from v4 to v5 using the [version 5 upgrade guide](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/guides/version-5-upgrade) as a reference.

Whilst only a handful of resources will be migrated in this demo, the same principles apply to all resources. The resources to be migrated are:

| Terraform v4 Resource               | Terraform v5 Resource                      |
| ----------------------------------- | ------------------------------------------ |
| `cloudflare_record`                 | `cloudflare_dns_record`                    |
| `cloudflare_zone_settings_override` | `cloudflare_zone_setting`                  |
| `cloudflare_access_application`     | `cloudflare_zero_trust_access_application` |
| `cloudflare_access_policy`          | `cloudflare_zero_trust_access_policy`      |
| `cloudflare_worker_script`          | `cloudflare_workers_script`                |
| `cloudflare_worker_route`           | `cloudflare_workers_route`                 |

For simplicity, we'll configure all resources in the same file, `main.tf`, and use `terraform.tfvars` to store our variables.

## Requirements

- Terraform
- A Cloudflare account with a Zero Trust team name configured (required for Access resources)
- A fresh zone
- A Cloudflare API token or API key
  - (recommended) [cf-vault](https://github.com/jacobbednarz/cf-vault) for secure storage of API tokens
- [brew](https://brew.sh/) for package management
- [jq](https://stedolan.github.io/jq/) for parsing JSON
- (optional) [gum](https://github.com/charmbracelet/gum) for interactive prompts
- (optional) [just](https://just.systems/) for simplified task running
- (optional) [uv](https://github.com/astral-sh/uv) for ad-hoc python scripts

Install all the things with `brew`:

```bash
brew install tfenv jq gum just uv
```

## Setup

Before you begin, **ACCOUNT_ID**, and **ZONE_NAME** must be set in both `terraform.tfvars` and the `justfile`.

> [!tip]
> We'll be using `uv` and a global API Key stored in `cf-vault` (under a `global` profile) in order to create the demo zone with `just create-zone`, and account-scoped token with `just create-token`.
>
> ⚠️ Once again, `ACCOUNT_ID` and `ZONE_NAME` MUST have been set in the `justfile` before running `just create-zone|create-token`!

### Create a zone

Create a **zone** (dashboard, API, pick your poison).

```bash
just create-zone
# success yields an indented JSON response {…}
# failure yields a JSON response with error details
{"success": false, "errors": [{"code": 1061, "message": "4to5.cflr.dev already exists"}], "messages": [], "result": null}
```

Keep hold of the returned `zone_id` for the next step.

### Generate an account-scoped token

The account-scoped token will be stored in `cf-vault` and used in `just` recipes for all Terraform operations.

> [!tip]
> If you'd prefer to create a token manually, you can use the [generate-token-payload.sh](generate-token-payload.sh) script to generate a token payload for use in manual API calls.

Generate an **account-scoped token** and add to `cf-vault`:

```bash
# generate a token and save output to token.txt
# pass in the zone_id from the previous step
just create-token <zone_id>
```

Copy the token value to your clipboard and add a profile to `cf-vault`:

```bash
# add the token to cf-vault
cf-vault add 4to5
# enter email and token value when prompted
```

Validate the token with `just verify-token`:

```bash
just verify-token
# example output
{"result":{"id":"f51a01a6f2944525fe7a30b1e4118da8","status":"active"},"success":true,"errors":[],"messages":[{"code":10000,"message":"This API Token is valid and active","type":null}]}%
```

Setup complete, let's initialise Terraform and provision our resources:

```bash
just init
just plan
just apply
```

To recap, the complete list of managed resources are:

```bash
❯ terraform state list
data.cloudflare_zones.this
cloudflare_access_application.this
cloudflare_access_policy.this
cloudflare_record.apex
cloudflare_record.txt
cloudflare_worker_route.this
cloudflare_worker_script.this
cloudflare_zone_settings_override.this
```

Run `just open` to open the demo zone in your browser. Use OTP to gain access with an @cloudflare.com email address.

## Moving to v5 with the help of GitHub Copilot Agent tasks

Given the interest in agentic coding tools I thought this would be the perfect opportunity to try out GitHub Copilot Agents.

To be clear, this is using a clean slate, zero config setup of any kind in GitHub, just a one-shot prompt to see what would happen.

### The prompt

> Create a pull request that migrates all terraform rresources to have full compatibility with Cloudflare terraform provider version 5. A migration guide is available at https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/guides/version-5-upgrade for reference.

### The result

Not bad! https://github.com/jwdeane/tf-4to5/pull/1

I needed to add [one extra comment](https://github.com/jwdeane/tf-4to5/pull/1#issuecomment-3331165927) to the PR to have Copilot remove binaries that it added to the PR.

With the (assumed) resource changes complete, lets run a `terraform plan` in the PR branch to see how things look:

```bash
git checkout copilot/fix-37982fdd-749c-45a0-8f87-a04c339440da
just plan

…lines of resources to add
Plan: 8 to add, 0 to change, 0 to destroy.
╷
│ Warning: Resource Destruction Considerations
│
│   with cloudflare_zone_setting.always_use_https,
│   on main.tf line 34, in resource "cloudflare_zone_setting" "always_use_https":
│   34: resource "cloudflare_zone_setting" "always_use_https" {
│
│ This resource cannot be destroyed from Terraform. If you create this resource, it will be present in the API until manually deleted.
│
│ (and one more similar warning elsewhere)
╷
│ Error: no schema available for cloudflare_access_policy.this while reading state; this is a bug in Terraform and should be reported
│ Error: no schema available for cloudflare_worker_script.this while reading state; this is a bug in Terraform and should be reported
│ Error: no schema available for cloudflare_zone_settings_override.this while reading state; this is a bug in Terraform and should be reported
│ Error: no schema available for cloudflare_record.txt while reading state; this is a bug in Terraform and should be reported
│ Error: no schema available for cloudflare_worker_route.this while reading state; this is a bug in Terraform and should be reported
│ Error: no schema available for cloudflare_access_application.this while reading state; this is a bug in Terraform and should be reported
│ Error: no schema available for cloudflare_record.apex while reading state; this is a bug in Terraform and should be reported
```

Well that's not ideal. But we haven't run any [`grit`](https://github.com/honeycombio/gritql) patterns yet.

The official migration guide https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/guides/migrating-renamed-resources suggests using `grit` to migrate resources, modify attributes, and update state.

But what if there were another way…

### ~~Lets `grit` it on~~ TIL there's a new `migrate` cli

[v5.10.1](https://github.com/cloudflare/terraform-provider-cloudflare/releases/tag/v5.10.1) of the Cloudflare Terraform provider saw the introduction of a new `migrate` cli, PR → https://github.com/cloudflare/terraform-provider-cloudflare/pull/6162.

In order to test this new cli, copy the working directory to a new directory (`main` branch, NOT the Copilot branch), delete `.git`, and re-init **with** `terraform.tfstate` commited (override `.gitignore` with `git add terraform.tfstate -f`). You could instead use a `git worktree`.

⚠️ this is **NOT ADVISED** anywhere other than in this testing scenario. The reason we'll commit `terraform.tfstate` in this test is so that we can see a diff of the changes that the`migrate` cli makes.

```bash
GOBIN=$(pwd) go install github.com/cloudflare/terraform-provider-cloudflare/cmd/migrate@next

./migrate --grit=false --transformer=true --zone-settings-module --skip-imports
Running Go-based YAML transformations...
Using embedded transformer configs from GitHub
  Downloading cloudflare_terraform_v5_block_to_attribute_configuration.yaml...
  Downloading cloudflare_terraform_v5_attribute_renames_configuration.yaml...
  Downloading cloudflare_terraform_v5_resource_renames_configuration.yaml...
  Downloading cloudflare_terraform_v5_attribute_renames_state.yaml...
  Downloading cloudflare_terraform_v5_resource_renames_state.yaml...
  Applying Block to attribute transformations...
      Transforming: /tf-4to5-migrate/main.tf
      SUCCESS: Transformed /tf-4to5-migrate/main.tf
      Transforming: /tf-4to5-migrate/provider.tf
      SUCCESS: Transformed /tf-4to5-migrate/provider.tf
  Applying Configuration attribute renames...
      Transforming: /tf-4to5-migrate/main.tf
      SUCCESS: Transformed /tf-4to5-migrate/main.tf
      Transforming: /tf-4to5-migrate/provider.tf
      SUCCESS: Transformed /tf-4to5-migrate/provider.tf
  Applying Configuration resource renames...
Transforming resource renames in: /tf-4to5-migrate/main.tf
Transforming resource renames in: /tf-4to5-migrate/provider.tf
  Applying State attribute renames...
  Applying State resource renames...
YAML transformations completed
--------------------------------------------------
Running Go transformations on configuration files...
Processing config directory: /tf-4to5-migrate
  ✓ Updated /tf-4to5-migrate/main.tf
Processing state file: /tf-4to5-migrate/terraform.tfstate
  ✓ Updated state file /tf-4to5-migrate/terraform.tfstate
Migration completed successfully!
```

That's proimising, no errors!

Bump the provider version to `~>5` in `provider.tf` and `terraform init -update` to activate the latest provider version.

Now lets run `just plan` and see where we stand:

```bash
│ Error: Unsupported block type
│
│   on main.tf line 11, in data "cloudflare_zones" "this":
│   11:   filter {
│
│ Blocks of type "filter" are not expected here.
╵
error: Recipe `plan` failed on line 26 with exit code 1
```

Manually update the `data.cloudflare_zones` resource as follows:

```terraform
data "cloudflare_zones" "this" {
  account = {
    id = var.account_id
  }
  name   = var.zone_name
  status = "active"
}
```

Now when re-running `just plan` we get:

```bash
╷
│ Error: Unsupported attribute
│
│   on main.tf line 18, in locals:
│   18:   zone_id = data.cloudflare_zones.this.zones[0].id
│
│ This object has no argument, nested block, or exported attribute named "zones".
╵
```

This is due to the [returned data structure](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/data-sources/zones#result-2) of the `data.cloudflare_zones` resource changing in v5. The fix is to update the `locals` config as follows (note the subtle change of `zones[0]` to `result[0]`):

```terraform
locals {
  zone_id = data.cloudflare_zones.this.result[0].id
}
```

Re-running `just plan` now results in:

```bash
Terraform will perform the following actions:

  # cloudflare_zero_trust_access_application.this will be updated in-place
  ~ resource "cloudflare_zero_trust_access_application" "this" {
      - allowed_idps               = [] -> null
      - enable_binding_cookie      = false -> null
      ~ http_only_cookie_attribute = false -> true
        id                         = "91fa6d3c-3581-4379-9513-0b20c2405013"
        name                       = "4to5 application"
      - options_preflight_bypass   = false -> null
      - service_auth_401_redirect  = false -> null
      - skip_interstitial          = false -> null
      - tags                       = [] -> null
        # (10 unchanged attributes hidden)
    }

  # cloudflare_zero_trust_access_policy.this will be updated in-place
  ~ resource "cloudflare_zero_trust_access_policy" "this" {
      - approval_required              = false -> null
      - exclude                        = [] -> null
        id                             = "6d82f051-08d5-4f18-8d78-6f0942efeada"
      - isolation_required             = false -> null
        name                           = "Allow Cloudflarians"
      - purpose_justification_required = false -> null
      - require                        = [] -> null
      + session_duration               = "24h"
        # (3 unchanged attributes hidden)
    }

  # cloudflare_zone_setting.this_always_use_https will be created
  + resource "cloudflare_zone_setting" "this_always_use_https" {
      + editable       = (known after apply)
      + enabled        = (known after apply)
      + id             = (known after apply)
      + modified_on    = (known after apply)
      + setting_id     = "always_use_https"
      + time_remaining = (known after apply)
      + value          = "on"
      + zone_id        = "2e4d08ea88405d35d95ab20acd961e8d"
    }

  # cloudflare_zone_setting.this_min_tls_version will be created
  + resource "cloudflare_zone_setting" "this_min_tls_version" {
      + editable       = (known after apply)
      + enabled        = (known after apply)
      + id             = (known after apply)
      + modified_on    = (known after apply)
      + setting_id     = "min_tls_version"
      + time_remaining = (known after apply)
      + value          = "1.2"
      + zone_id        = "2e4d08ea88405d35d95ab20acd961e8d"
    }

Plan: 2 to add, 2 to change, 0 to destroy.
╷
│ Warning: Resource Destruction Considerations
│
│   with cloudflare_zone_setting.this_min_tls_version,
│   on main.tf line 61, in resource "cloudflare_zone_setting" "this_min_tls_version":
│   61: resource "cloudflare_zone_setting" "this_min_tls_version" {
│
│ This resource cannot be destroyed from Terraform. If you create this resource, it will be present in the API until manually deleted.
│
│ (and one more similar warning elsewhere)
```

That's more like it. We can see one attribute is being added/changed to `cloudflare_zero_trust_access_application` and `cloudflare_zero_trust_access_policy` respectively, and two new resources are being added for the discreet `cloudflare_zone_setting` resources in v5.

Now we can run `just apply` to apply the changes:

```bash
just apply
…snip…
Do you want to perform these actions?
  Terraform will perform the actions described above.
  Only 'yes' will be accepted to approve.

  Enter a value: yes

cloudflare_zone_setting.this_always_use_https: Creating...
cloudflare_zone_setting.this_min_tls_version: Creating...
cloudflare_zero_trust_access_policy.this: Modifying... [id=6d82f051-08d5-4f18-8d78-6f0942efeada]
cloudflare_zone_setting.this_always_use_https: Creation complete after 1s [id=always_use_https]
cloudflare_zero_trust_access_policy.this: Modifications complete after 1s [id=6d82f051-08d5-4f18-8d78-6f0942efeada]
cloudflare_zero_trust_access_application.this: Modifying... [id=91fa6d3c-3581-4379-9513-0b20c2405013]
cloudflare_zone_setting.this_min_tls_version: Creation complete after 1s [id=min_tls_version]
cloudflare_zero_trust_access_application.this: Modifications complete after 0s [id=91fa6d3c-3581-4379-9513-0b20c2405013]
╷
│ Warning: Resource Destruction Considerations
│
│   with cloudflare_zone_setting.this_always_use_https,
│   on main.tf line 61, in resource "cloudflare_zone_setting" "this_always_use_https":
│   61: resource "cloudflare_zone_setting" "this_always_use_https" {
│
│ This resource cannot be destroyed from Terraform. If you create this resource, it will be present in the API until manually deleted.
│
│ (and one more similar warning elsewhere)
╵

Apply complete! Resources: 2 added, 2 changed, 0 destroyed.
```

🎉 🧨 🎤 💥 And we're done!

### Bonus Round: how did Copilot compare to the `migrate` cli?

Ignoring whitespace, if we diff `main.tf` between the Copilot generated output and the `migrate` output we get the following:

```diff
diff --git a/main.tf b/../tf-4to5-copilot/main.tf
index 6982f04..69c3d9e 100644
--- a/main.tf
+++ b/../tf-4to5-copilot/main.tf
@@ -8,9 +8,6 @@ variable "zone_name" {
   type = string
 }
 data "cloudflare_zones" "this" {
-  account = {
-    id = var.account_id
-  }
   name   = var.zone_name
   status = "active"
 }
@@ -30,7 +27,7 @@ resource "cloudflare_dns_record" "txt" {
   content = "\"hello world\""
   zone_id = local.zone_id
   name    = "@"
-  ttl     = 1
+  ttl     = 3600
 }
 resource "cloudflare_zero_trust_access_application" "staging_app" {
   name                      = "${var.demo_name} application"
@@ -41,6 +38,7 @@ resource "cloudflare_zero_trust_access_application" "staging_app" {
   policies                  = [{ id = cloudflare_zero_trust_access_policy.this.id }]
   account_id                = var.account_id
 }
+
 resource "cloudflare_zero_trust_access_policy" "this" {
   account_id = var.account_id
   name       = "Allow Cloudflarians"
@@ -51,19 +49,18 @@ resource "cloudflare_workers_script" "this" {
   account_id  = var.account_id
   script_name = var.demo_name
   content     = file("worker.js")
-  main_module = "worker.js"
 }
 resource "cloudflare_workers_route" "this" {
   zone_id = local.zone_id
   pattern = "${var.zone_name}/*"
   script  = cloudflare_workers_script.this.script_name
 }
-resource "cloudflare_zone_setting" "this_always_use_https" {
+resource "cloudflare_zone_setting" "always_use_https" {
   zone_id    = local.zone_id
   setting_id = "always_use_https"
   value      = "on"
 }
-resource "cloudflare_zone_setting" "this_min_tls_version" {
+resource "cloudflare_zone_setting" "min_tls_version" {
   zone_id    = local.zone_id
   setting_id = "min_tls_version"
   value      = "1.2"
```

The differences are:

- Copilot missed the `account` nested attribute in `data.cloudflare_zones`
- Copilot missed the `main_module` value in `cloudflare_workers_script`
- Copilot decided to change the TXT `ttl` in `cloudflare_dns_record.txt` from `1` to `3600`
- Copilot prefixed the `cloudflare_zone_setting` resources with `this_`

…and that's it!
