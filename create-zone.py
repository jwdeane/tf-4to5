# /// script
# requires-python = ">=3.12"
# dependencies = [
#     "cloudflare",
# ]
# ///

import cloudflare
import json
import sys


def main(account_id, zone_name):
    """Create a Cloudflare zone."""
    cf = cloudflare.Cloudflare()

    try:
        zone = cf.zones.create(name=zone_name, account={"id": account_id})
        print(zone.to_json())
    except cloudflare.BadRequestError as e:
        print(json.dumps(e.response.json()), file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(
            "Usage: uv run --script create-zone.py <account_id> <zone_name>",
            file=sys.stderr,
        )
        sys.exit(1)

    account_id = sys.argv[1]
    zone_name = sys.argv[2]
    main(account_id, zone_name)
