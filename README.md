# Terraform v4 to v5 migration

A walkthrough on migrating Cloudflare resources from v4 to v5 using the [version 5 upgrade guide](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/guides/version-5-upgrade) as a reference.

Whilst only a handful of resources will be migrated in this demo, the same principles apply to all resources. The resources to be migrated are:

| Terraform v4 Resource | Terraform v5 Resource |
|------------------------|------------------------|
| `cloudflare_record` | `cloudflare_dns_record` |
| `cloudflare_zone_settings_override` | `cloudflare_zone_setting` |
| `cloudflare_access_application` | `cloudflare_zero_trust_access_application` |
| `cloudflare_access_policy` | `cloudflare_zero_trust_access_policy` |
| `cloudflare_worker` | `cloudflare_worker_script` |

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
$ just create-zone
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
$ just create-token <zone_id>
```

Copy the token value to your clipboard and add a profile to `cf-vault`:

```bash
# add the token to cf-vault
$ cf-vault add 4to5
# enter email and token value when prompted
```

Validate the token with `just verify-token`:

```bash
$ just verify-token          
# example output
{"result":{"id":"f51a01a6f2944525fe7a30b1e4118da8","status":"active"},"success":true,"errors":[],"messages":[{"code":10000,"message":"This API Token is valid and active","type":null}]}%  
```

Setup complete, let's initialise Terraform and provision our resources:

```bash
$ just init
$ just plan
$ just apply
```

To recap, the complete list of managed resources are:

```bash
❯ terraform state list
data.cloudflare_zones.this
cloudflare_access_application.staging_app
cloudflare_access_policy.this
cloudflare_record.apex
cloudflare_record.txt
cloudflare_worker_route.this
cloudflare_worker_script.this
cloudflare_zone_settings_override.this
```

Run `just open` to open the demo zone in your browser.

## Moving to v5

