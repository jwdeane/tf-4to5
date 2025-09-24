#!/usr/bin/env bash
set -euo pipefail

# Use gum to prompt for required variables
ACCOUNT_ID=$(gum input --placeholder "Enter Cloudflare Account ID" --prompt "Account ID: " --value "")
ZONE_ID=$(gum input --placeholder "Enter Cloudflare Zone ID" --prompt "Zone ID: " --value "")
DEMO_NAME=$(gum input --placeholder "Enter Demo Name" --prompt "Demo Name: " --value "4to5")

payload=$(
    jq -n \
    --arg account_id "$ACCOUNT_ID" \
    --arg zone_id "$ZONE_ID" \
    --arg demo_name "$DEMO_NAME" \
    '
    {
        "name": $demo_name,
        "condition": {},
        "policies": [
            {
                "effect": "allow",
                "resources": {
                    ("com.cloudflare.api.account." + $account_id): "*"      # Restrict to demo account
            },
            "permission_groups": [
                { "id": "1e13c5124ca64b72b1969a67e8829049" },               # Access: Apps and Policies Write
                { "id": "e086da7e2179491d91ee5f35b3ca210a" }                # Workers Scripts Write
            ]
            },
            {
                "effect": "allow",
                "resources": {
                    ("com.cloudflare.api.account.zone." + $zone_id): "*"    # Restrict to demo zone
            },
            "permission_groups": [
                { "id": "4755a26eedb94da69e1066d98aa820be" },               # DNS Write
                { "id": "28f4b596e7d643029c524985477ae49a" },               # Workers Routes Write
                { "id": "e6d2666161e84845a636613608cee8d5" },               # Zone Write
                { "id": "3030687196b94b638145a3953da2b699" }                # Zone Settings Write
            ]
            }
        ]
    }
    '
)

echo "$payload"