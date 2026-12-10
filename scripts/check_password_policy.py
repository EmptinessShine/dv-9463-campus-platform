"""CI gate: verify /api/admin/check-password enforces variant password policy."""

import os
import sys
from pathlib import Path

from fastapi.testclient import TestClient

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

os.environ["SECRET_KEY"] = "ci-password-policy-test-secret-key-32chars"
os.environ["DB_URL"] = "sqlite://"
os.environ["STORAGE_BACKEND"] = "local"
os.environ["BUCKET"] = "/tmp/pw-test-uploads"
os.environ["PASSWORD_MIN_LENGTH"] = "12"
os.environ["PASSWORD_REQUIRE_SYMBOL"] = "true"

from app.main import create_app  # noqa: E402

WEAK_PASSWORDS = [
    ("Short1!Abcd", "below min length 12"),
    ("NoSymbol12345", "missing required symbol"),
    ("alllowercase!1", "missing uppercase letter"),
    ("password", "common password"),
]

STRONG_PASSWORDS = [
    "Tourn@ment26",
    "Sp0rts#League2026!",
]


def main() -> int:
    failures = 0
    with TestClient(create_app()) as client:
        for pw, reason in WEAK_PASSWORDS:
            resp = client.post("/api/admin/check-password", json={"password": pw})
            data = resp.json()
            if resp.status_code != 200 or data.get("ok") is not False:
                print(f"FAIL: weak password ({reason}) unexpectedly passed: {data}", file=sys.stderr)
                failures += 1
            else:
                print(f"PASS: rejected weak password ({reason})")

        for pw in STRONG_PASSWORDS:
            resp = client.post("/api/admin/check-password", json={"password": pw})
            data = resp.json()
            if resp.status_code != 200 or data.get("ok") is not True:
                print(f"FAIL: strong password rejected: {data}", file=sys.stderr)
                failures += 1
            else:
                print(f"PASS: accepted strong password (len={len(pw)})")

    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
