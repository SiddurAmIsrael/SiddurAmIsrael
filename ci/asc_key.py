"""Writes the App Store Connect key of the Codemagic integration for fastlane."""
import json
import os
import sys

fd = os.open(sys.argv[1], os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
with os.fdopen(fd, "w") as f:
    json.dump({
        "key_id": os.environ["APP_STORE_CONNECT_KEY_IDENTIFIER"],
        "issuer_id": os.environ["APP_STORE_CONNECT_ISSUER_ID"],
        "key": os.environ["APP_STORE_CONNECT_PRIVATE_KEY"],
        "in_house": False,
    }, f)
