# /// script
# requires-python = ">=3.12"
# dependencies = [
#     "cloudflare",
# ]
# ///

import sys
from cloudflare import Cloudflare


def delete_account_token(token_id: str, account_id: str):
    """
    Delete an account-scoped token using the Cloudflare API.

    Args:
        token_id: ID of the token to delete
        account_id: Cloudflare account ID
    """


def main(account_id: str, token_id: str) -> None:
    cf = Cloudflare()

    token_payload = {
        "token_id": token_id,
        "account_id": account_id,
    }

    try:
        print(f"Deleting token {token_id} in account {account_id}...")
        cf.accounts.tokens.delete(**token_payload)
        print("✅ Token deleted successfully!")
    except Exception as e:
        print(f"Error deleting token: {e}")
        sys.exit(1)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(
            "Usage: uv run --script delete-token.py <account_id> <token_id>",
            file=sys.stderr,
        )
        sys.exit(1)

    account_id = sys.argv[1]
    token_id = sys.argv[2]
    main(account_id, token_id)
