#!/usr/bin/env python3
"""Reports what is broken (errors) or still on example values (warnings)."""
import hashlib
import re
import shutil
import sys

import strings
from configure import ROOT, ConfigError, load_app_config, load_env, parse

PLACEHOLDER_ICON = "ee30a26562464a679322fcb61ee8f8ea55a76a272ede06f3be082d906dae0985"

errors, warnings = [], []


def check_tools():
    for tool, fix in (("xcodebuild", "install Xcode"), ("xcodegen", "run: brew install xcodegen")):
        if not shutil.which(tool):
            errors.append(f"{tool} not found: {fix}")


def check_config():
    try:
        app = load_app_config()
        for env in ("dev", "prod"):
            if not (ROOT / f".env.{env}").exists():
                warnings.append(f".env.{env} missing: copy .env.example")
                continue
            empty = [key for key, value in load_env(env).items() if not value]
            if empty:
                warnings.append(f".env.{env}: empty keys (demo mode or placeholder): {', '.join(empty)}")
    except ConfigError as error:
        errors.append(str(error))
        return
    for key, value in app.items():
        if key != "display_name" and ("example.com" in value or value.startswith("com.example.") or not value):
            warnings.append(f"app.config.yml: {key} still has an example or empty value")
    if len(app["app_name"]) > 12 and not app["display_name"]:
        warnings.append("app.config.yml: app_name may be cut under the icon: set display_name")


def check_publishing():
    for env in ("dev", "prod"):
        path = ROOT / f".env.server.{env}"
        if not path.exists():
            warnings.append(f"{path.name} missing: copy .env.server.example")
            continue
        empty = [key for key, value in parse(path, "=").items() if not value]
        if empty:
            warnings.append(f"{path.name}: empty keys: {', '.join(empty)}")
    texts = (ROOT / "fastlane" / "metadata").rglob("*.txt")
    todo = sum(text.read_text().strip() == "TODO" for text in texts)
    if todo:
        warnings.append(f"fastlane/metadata: {todo} store texts are still TODO")
    icon = ROOT / "App" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "icon.png"
    if icon.exists() and hashlib.sha256(icon.read_bytes()).hexdigest() == PLACEHOLDER_ICON:
        warnings.append("the app icon is still the placeholder")


def check_links():
    for doc in ROOT.rglob("*.md"):
        if "build" in doc.relative_to(ROOT).parts:
            continue
        for target in re.findall(r"\]\(([^)\s]+)\)", doc.read_text()):
            path = target.split("#")[0]
            if path and "://" not in path and not path.startswith("mailto:"):
                if not (doc.parent / path).exists():
                    errors.append(f"{doc.relative_to(ROOT)}: broken link to {target}")


def main():
    strict = "--strict" in sys.argv
    check_tools()
    check_config()
    check_publishing()
    check_links()
    errors.extend(strings.problems())
    for message in errors:
        print(f"error: {message}")
    for message in warnings:
        print(f"warning: {message}")
    print(f"{len(errors)} error(s), {len(warnings)} warning(s)")
    sys.exit(1 if errors or (strict and warnings) else 0)


if __name__ == "__main__":
    main()
