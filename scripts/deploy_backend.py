#!/usr/bin/env python3
"""Applies migrations, sets secrets and deploys the Edge Functions."""
import subprocess
import sys
import tempfile
from pathlib import Path

import server_env
from configure import ROOT, ConfigError, load_app_config

PLAIN = ("APNS_KEY_ID", "APPLE_SIGNIN_KEY_ID", "REVENUECAT_WEBHOOK_SECRET", "PUSH_SECRET")
KEY_FILES = {"APNS_KEY_PATH": "APNS_PRIVATE_KEY", "APPLE_SIGNIN_KEY_PATH": "APPLE_SIGNIN_PRIVATE_KEY"}


def supabase(*args):
    subprocess.run(["supabase", *args], cwd=ROOT, check=True)


def main():
    env = sys.argv[1] if len(sys.argv) > 1 else "dev"
    app = load_app_config()
    server = server_env.load(env, ("SUPABASE_PROJECT_REF", "REVENUECAT_WEBHOOK_SECRET", "PUSH_SECRET"))
    secrets = {
        "APPLE_TEAM_ID": app["apple_team_id"],
        "APPLE_BUNDLE_ID": app["bundle_id"],
        "ENTITLEMENT_ID": app["entitlement_id"],
        **{key: server.get(key, "") for key in PLAIN},
    }
    for path_key, secret in KEY_FILES.items():
        if server.get(path_key):
            path = Path(server[path_key]).expanduser()
            if not path.is_file():
                raise ConfigError(f"{path_key}: no file at {path}")
            secrets[secret] = path.read_text().strip().replace("\n", "\\n")

    supabase("link", "--project-ref", server["SUPABASE_PROJECT_REF"])
    supabase("db", "push")
    with tempfile.NamedTemporaryFile("w", suffix=".env") as file:
        file.write("".join(f'{key}="{value}"\n' for key, value in secrets.items() if value))
        file.flush()
        supabase("secrets", "set", "--env-file", file.name)
    supabase("functions", "deploy")
    missing = [key for key in KEY_FILES if not server.get(key)]
    if missing:
        print(f"warning: not set, the related feature will not work: {', '.join(missing)}")
    print("Done. First deploy only: create the Vault secrets (see docs/guides/backend.md).")


if __name__ == "__main__":
    try:
        main()
    except (ConfigError, subprocess.CalledProcessError) as error:
        sys.exit(f"error: {error}")
