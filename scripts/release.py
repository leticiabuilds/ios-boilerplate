#!/usr/bin/env python3
"""Refuses to ship an app that is not configured, then runs fastlane."""
import os
import shutil
import subprocess
import sys
from pathlib import Path

import server_env
from configure import ROOT, ConfigError, has_placeholder_icon, load_app_config, load_env

REQUIRED_KEYS = ("TERMS_URL", "PRIVACY_URL", "SUPABASE_URL", "SUPABASE_ANON_KEY", "REVENUECAT_API_KEY")


def blockers(lane, app, env):
    """Anything that would ship a demo or placeholder app."""
    found = [f".env.prod: {key} is empty" for key in REQUIRED_KEYS if not env[key]]
    found += [f".env.prod: {key} is still the example" for key, value in env.items() if "example.com" in value]
    if env["REVENUECAT_API_KEY"].startswith("test_"):
        found.append(".env.prod: REVENUECAT_API_KEY is a Test Store key (release builds crash with it)")
    if app["login_required"] == "true" and not env["GOOGLE_IOS_CLIENT_ID"]:
        found.append(".env.prod: GOOGLE_IOS_CLIENT_ID is empty (the Google button would fail)")
    if app["bundle_id"].startswith("com.example."):
        found.append("app.config.yml: bundle_id is still the example")
    if not app["apple_team_id"]:
        found.append("app.config.yml: apple_team_id is empty")
    for key, value in app.items():
        if "example.com" in value:
            found.append(f"app.config.yml: {key} is still the example")
    if has_placeholder_icon():
        found.append("the app icon is still the placeholder")
    if lane == "release":
        for text in sorted((ROOT / "fastlane" / "metadata").rglob("*.txt")):
            if text.read_text().strip() == "TODO":
                found.append(f"{text.relative_to(ROOT)}: still TODO")
    return found


def main():
    lane = sys.argv[1] if len(sys.argv) > 1 else ""
    if lane not in ("beta", "release"):
        raise ConfigError("usage: release.py beta|release")
    problems = blockers(lane, load_app_config(), load_env("prod"))
    if problems:
        raise ConfigError("not ready to ship:\n  " + "\n  ".join(problems))
    server = server_env.load("prod", ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_PATH"))
    if not shutil.which("fastlane"):
        raise ConfigError("fastlane not found: brew install fastlane")

    subprocess.run(["make", "generate", "ENV=prod"], cwd=ROOT, check=True)
    environment = {**os.environ, **{key: value for key, value in server.items() if value}}
    subprocess.run(["fastlane", lane], cwd=ROOT, env=environment, check=True)

    if server.get("SENTRY_AUTH_TOKEN") and shutil.which("sentry-cli"):
        for symbols in Path(ROOT / "build" / "release").glob("*.dSYM.zip"):
            subprocess.run(["sentry-cli", "debug-files", "upload", str(symbols)],
                           cwd=ROOT, env=environment, check=True)
    elif load_env("prod")["SENTRY_DSN"]:
        print("warning: crash symbols not uploaded (set SENTRY_AUTH_TOKEN and install sentry-cli)")


if __name__ == "__main__":
    try:
        main()
    except (ConfigError, subprocess.CalledProcessError) as error:
        sys.exit(f"error: {error}")
