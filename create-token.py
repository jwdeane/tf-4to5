# /// script
# requires-python = ">=3.12"
# dependencies = [
#     "cloudflare",
# ]
# ///

import sys
from cloudflare import Cloudflare


def create_account_token(demo_name: str, account_id: str, zone_id: str):
    """
    Create an account-scoped token using the Cloudflare API.

    Args:
        demo_name: Name for the token
        account_id: Cloudflare account ID
        zone_id: Cloudflare zone ID

    Returns:
        Cloudflare API response object containing token information
    """
    # Initialize Cloudflare client
    cf = Cloudflare()

    # Token payload based on token.jsonc with variable substitution
    token_payload = {
        "account_id": account_id,
        "name": demo_name,
        "condition": {},
        "policies": [
            {
                "effect": "allow",
                "resources": {
                    f"com.cloudflare.api.account.{account_id}": "*"  # Restrict to demo account
                },
                "permission_groups": [
                    {
                        "id": "1e13c5124ca64b72b1969a67e8829049"
                    },  # Access: Apps and Policies Write
                    {"id": "e086da7e2179491d91ee5f35b3ca210a"},  # Workers Scripts Write
                ],
            },
            {
                "effect": "allow",
                "resources": {
                    f"com.cloudflare.api.account.zone.{zone_id}": "*"  # Restrict to demo zone
                },
                "permission_groups": [
                    {"id": "4755a26eedb94da69e1066d98aa820be"},  # DNS Write
                    {"id": "28f4b596e7d643029c524985477ae49a"},  # Workers Routes Write
                    {"id": "e6d2666161e84845a636613608cee8d5"},  # Zone Write
                    {"id": "3030687196b94b638145a3953da2b699"},  # Zone Settings Write
                ],
            },
        ],
    }

    try:
        response = cf.accounts.tokens.create(**token_payload)
        return response
    except Exception as e:
        print(f"Error creating token: {e}")
        raise


def main(account_id: str, zone_id: str) -> None:
    """Main function to create Cloudflare account token."""

    demo_name = "4to5"

    print(
        f"Creating token '{demo_name}' for account {account_id} and zone {zone_id}..."
    )

    try:
        result = create_account_token(demo_name, account_id, zone_id)

        print("✅ Token created successfully!")

        if (
            hasattr(result, "value")
            and hasattr(result, "id")
            and hasattr(result, "name")
        ):
            print(f"Token ID: {result.id}")
            print(f"Token Value: {result.value}")
            print(f"Token Name: {result.name}")
            print(f"Token Status: {getattr(result, 'status', 'unknown')}")

            with open("token.txt", "w") as f:
                f.write(f"Token ID: {result.id}\n")
                f.write(f"Token Value: {result.value}\n")
                f.write(f"Token Name: {result.name}\n")
                f.write(f"Token Status: {getattr(result, 'status', 'unknown')}\n")
            print("Token details saved to 'token.txt'")
        else:
            print(f"Response: {result}")
            print("Note: Token created but some details may be missing")

    except Exception as e:
        print(f"❌ Failed to create token: {e}")
        sys.exit(1)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(
            "Usage: uv run --script create-token.py <account_id> <zone_id>",
            file=sys.stderr,
        )
        sys.exit(1)

    account_id = sys.argv[1]
    zone_id = sys.argv[2]
    main(account_id, zone_id)
