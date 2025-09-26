# Modify ACCOUNT_ID and ZONE_NAME values

ACCOUNT_ID := "1264dd6e6cc190c7c7527289dd3aa799"
DEMO_NAME := "4to5"
ZONE_NAME := "4to5.cflr.dev"

_default:
    just --list

# format the justfile
@fmt:
    just --fmt --unstable

# terraform init
@init:
    terraform init -upgrade
    echo "\n💡 If changing provider version, remember to reload your editor for the LSP to pickup the changes."

# terraform fmt and validate
check:
    terraform fmt
    terraform validate

# terraform plan
plan:
    cf-vault exec {{ DEMO_NAME }} -- terraform plan

# terraform apply
apply:
    cf-vault exec {{ DEMO_NAME }} -- terraform apply

# terraform destroy
destroy:
    cf-vault exec {{ DEMO_NAME }} -- terraform destroy

# verify token with cf-vault
@verify-token:
    cf-vault exec {{ DEMO_NAME }} -- bash -c "curl https://api.cloudflare.com/client/v4/accounts/{{ ACCOUNT_ID }}/tokens/verify -H \"authorization: bearer \$CLOUDFLARE_API_TOKEN\""

# create an account-scoped token
[no-exit-message]
@create-token zone_id:
    cf-vault exec global -- uv run --script create-token.py {{ ACCOUNT_ID }} {{ zone_id }}


# delete an account-scoped token
[no-exit-message]
delete-token:
    #!/usr/bin/env bash
    if [ ! -f token.txt ]; then
        echo "token.txt not found"
        exit 1
    fi
    TOKEN=$(awk '/^Token ID:/ {print $3}' token.txt)
    rm token.txt
    cf-vault exec global -- uv run --script delete-token.py {{ ACCOUNT_ID }} $TOKEN

# create the demo zone
[no-exit-message]
@create-zone zone_name=ZONE_NAME:
    cf-vault exec global -- uv run --script create-zone.py {{ ACCOUNT_ID }} {{ zone_name }}

# open demo url in browser
open:
    open https://{{ ZONE_NAME }}
