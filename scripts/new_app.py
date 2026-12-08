#!/usr/bin/env python3
"""Creates an independent copy of this boilerplate for a new app."""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

from configure import APP_KEYS, CHOICES, PATTERNS, ROOT, ConfigError

REQUIRED = {"name": "App name", "bundle_id": "Bundle id", "dir": "Folder to create"}
# option name -> key in app.config.yml
OPTIONS = {
    "name": "app_name", "bundle_id": "bundle_id", "team_id": "apple_team_id", "url_scheme": "url_scheme",
    "support_email": "support_email", "paywall_mode": "paywall_mode", "login_required": "login_required",
}


# option name -> key in .env.dev and .env.prod
ENV_OPTIONS = {"terms_url": "TERMS_URL", "privacy_url": "PRIVACY_URL"}


def ignored(directory, names):
    """Leaves out secrets, generated files and build output."""
    skip = set()
    for name in names:
        path = Path(directory) / name
        secret = name.startswith(".env") and not name.endswith(".example")
        generated = name in {"build", "__pycache__", ".git", ".DS_Store", "Info.plist", "Generated.xcconfig",
                             "report.xml", ".temp", ".branches"}
        if secret or generated or name.endswith((".xcodeproj", ".entitlements", ".p8", ".p12")):
            skip.add(path.name)
    return skip


def set_value(text, key, value):
    quoted = f'"{value}"' if any(c in value for c in ':#"\'') and "://" not in value or not value else value
    return re.sub(rf"^{key}:.*$", lambda _: f"{key}: {quoted}", text, flags=re.M)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for option in (*OPTIONS, *ENV_OPTIONS, "dir"):
        parser.add_argument(f"--{option.replace('_', '-')}", dest=option)
    args = vars(parser.parse_args())

    for option, question in REQUIRED.items():
        if not args[option] and sys.stdin.isatty():
            args[option] = input(f"{question}: ").strip()
    missing = [f"--{option.replace('_', '-')}" for option in REQUIRED if not args[option]]
    if missing:
        raise ConfigError(f"missing: {' '.join(missing)}")

    slug = re.sub(r"[^a-z0-9]", "", args["name"].lower()) or "app"
    args["url_scheme"] = args["url_scheme"] or (slug if slug[0].isalpha() else f"app{slug}")
    values = {OPTIONS[option]: args[option] for option in OPTIONS if args[option]}
    for key, value in values.items():
        if key in CHOICES and value not in CHOICES[key]:
            raise ConfigError(f"{key} must be one of: {', '.join(CHOICES[key])}")
        if key in PATTERNS and not re.fullmatch(PATTERNS[key], value):
            raise ConfigError(f"{key} '{value}' is not valid")
        if "\n" in value or '"' in value:
            raise ConfigError(f"{key} cannot contain quotes or line breaks")
    assert set(values) <= set(APP_KEYS)
    links = {ENV_OPTIONS[option]: args[option] for option in ENV_OPTIONS if args[option]}
    for key, value in links.items():
        if not re.fullmatch(r"https?://\S+", value):
            raise ConfigError(f"{key} '{value}' is not a web address")

    target = Path(args["dir"]).expanduser().resolve()
    if target.exists():
        raise ConfigError(f"{target} already exists")
    if ROOT in target.parents:
        raise ConfigError("create the app outside the boilerplate folder")

    shutil.copytree(ROOT, target, ignore=ignored)
    # The boilerplate's license, contacts and contribution rules are not those of your app.
    for name in ("LICENSE", "SECURITY.md", "CONTRIBUTING.md"):
        (target / name).unlink(missing_ok=True)
    readme = target / "README.md"
    readme.write_text(readme.read_text().split("\n## Contributing\n")[0])
    shutil.rmtree(target / ".github", ignore_errors=True)

    config = (target / "app.config.yml").read_text()
    for key, value in values.items():
        config = set_value(config, key, value)
    (target / "app.config.yml").write_text(config)

    supabase = target / "supabase" / "config.toml"
    supabase.write_text(re.sub(r'^project_id = .*$', f'project_id = "{slug}"', supabase.read_text(), flags=re.M))
    for env in ("dev", "prod"):
        text = (target / ".env.example").read_text()
        for key, value in links.items():
            text = re.sub(rf"^{key}=.*$", lambda _: f"{key}={value}", text, flags=re.M)
        (target / f".env.{env}").write_text(text)
    subprocess.run(["git", "init", "-q"], cwd=target, check=True)

    print(f"Created {target}\nNext: cd {target} && make setup && make test\n"
          "Then follow docs/guides/new-app.md")


if __name__ == "__main__":
    try:
        main()
    except (ConfigError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"error: {error}")
