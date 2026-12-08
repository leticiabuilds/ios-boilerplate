#!/usr/bin/env python3
"""Creates an independent copy of this boilerplate for a new app."""
import argparse
import re
import shutil
import subprocess
import sys
import unicodedata
from pathlib import Path

from configure import APP_KEYS, CHOICES, PATTERNS, ROOT, ConfigError

REQUIRED = {"name": "App name", "bundle_id": "Bundle id", "dir": "Folder to create"}
# option name -> key in app.config.yml
OPTIONS = {
    "name": "app_name", "display_name": "display_name", "bundle_id": "bundle_id", "team_id": "apple_team_id", "url_scheme": "url_scheme",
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


def replace_between(text, start, end, new):
    """Replaces from the line `start` up to, not including, the line `end`."""
    first = text.index(start)
    return text[:first] + new + text[text.index(end, first):]


def make_it_yours(target, name):
    """Turns the texts that describe the boilerplate into texts about the new app."""
    # MIT asks that the notice goes with copies. Your app's own license is your choice.
    (target / "LICENSE").rename(target / "LICENSE.boilerplate")
    for file in ("SECURITY.md", "CONTRIBUTING.md"):
        (target / file).unlink(missing_ok=True)
    shutil.rmtree(target / ".github", ignore_errors=True)

    (target / "README.md").write_text(f"""# {name}

An iOS app made with SwiftUI.

## Run

```sh
make setup
make test
make run
```

## Configure and publish

- [Checklist for this app](docs/guides/new-app.md)
- [Settings](docs/guides/configuration.md)
- [Publishing](docs/guides/release.md)
- [Commands and rules for people and agents](AGENTS.md)

Started from [ios-boilerplate](https://github.com/leticiabuilds/ios-boilerplate), see `LICENSE.boilerplate`.
""")
    (target / "CHANGELOG.md").write_text("# Changelog\n\n## Unreleased\n\n- Created from ios-boilerplate.\n")

    agents = target / "AGENTS.md"
    text = agents.read_text()
    text = replace_between(text, "SwiftUI iOS 18", "## Setup, step by step",
                           f"{name}: an iOS 18 app in SwiftUI, created from ios-boilerplate.\n\n")
    text = replace_between(text, "1. `make setup`", "3. `app.config.yml`",
                           "1. `make setup`, `make test`, `make run`. Without keys the app runs in demo mode.\n"
                           "2. The app identity is already set. `make setup` creates `.env.dev` and `.env.prod`.\n")
    text = text.replace("- Never commit keys, real identifiers or personal data. Use example values.",
                        "- Never commit keys, secrets or other people's data.")
    text = text.replace("- Native SwiftUI components only. No custom styling.",
                        "- Prefer native SwiftUI components. The template has no visual identity: give this app its own.")
    text = text.replace("[New app checklist]", "[Checklist for this app]")
    text = "".join(line for line in text.splitlines(True) if not line.startswith("| `make new-app"))
    agents.write_text(text)

    drop_new_app(target)

    if len(name) <= 30:  # App Store limit
        for file in (target / "fastlane" / "metadata").glob("*/name.txt"):
            file.write_text(name + "\n")


def drop_new_app(target):
    """An app is not a template: the command that copies the boilerplate leaves with the boilerplate."""
    (target / "scripts" / "new_app.py").unlink()
    makefile = target / "Makefile"
    text = makefile.read_text().replace(" new-app\n", "\n")
    makefile.write_text(text[:text.index("# make new-app ")].rstrip() + "\n")
    checklist = target / "docs" / "guides" / "new-app.md"
    text = replace_between(checklist.read_text(), "## 1. Create the copy", "## 2.", "")
    for old, new in (("## 2.", "## 1."), ("## 3.", "## 2."), ("## 4.", "## 3.")):
        text = text.replace(old, new)
    checklist.write_text(text.replace("## 5. [", "## 4. [").replace("# New app checklist", "# Checklist for this app"))
    recipes = target / "docs" / "agents" / "recipes.md"
    lines = [line for line in recipes.read_text().splitlines(True) if "scripts/new_app.py" not in line]
    recipes.write_text("".join(lines).replace("7. Document it in", "6. Document it in"))


def use_scheme(target, scheme):
    """Deep link examples in the docs must open this app."""
    for doc in (target / "docs").rglob("*.md"):
        text = doc.read_text()
        if "boilerplate://" in text:
            doc.write_text(text.replace("boilerplate://", f"{scheme}://"))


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

    plain = unicodedata.normalize("NFKD", args["name"]).encode("ascii", "ignore").decode()
    slug = re.sub(r"[^a-z0-9]", "", plain.lower()) or "app"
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
    if target.exists() and (not target.is_dir() or any(f.name != ".DS_Store" for f in target.iterdir())):
        raise ConfigError(f"{target} already exists and is not an empty folder")
    if ROOT in target.parents:
        raise ConfigError("create the app outside the boilerplate folder")

    shutil.copytree(ROOT, target, ignore=ignored, dirs_exist_ok=True)
    make_it_yours(target, args["name"])

    config = (target / "app.config.yml").read_text()
    for key, value in values.items():
        config = set_value(config, key, value)
    (target / "app.config.yml").write_text(config)
    use_scheme(target, args["url_scheme"])

    supabase = target / "supabase" / "config.toml"
    # From the bundle id, so two apps with the same name never share a local database.
    local_id = args["bundle_id"].lower().replace(".", "-")[-40:].strip("-")
    supabase.write_text(re.sub(r'^project_id = .*$', f'project_id = "{local_id}"', supabase.read_text(), flags=re.M))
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
