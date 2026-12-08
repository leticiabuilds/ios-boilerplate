#!/usr/bin/env python3
"""Reports what is broken (errors) or still on example values (warnings)."""
import re
import shutil
import sys

import strings
from configure import ROOT, ConfigError, load_app_config, load_env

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
        if "example.com" in value or value.startswith("com.example.") or not value:
            warnings.append(f"app.config.yml: {key} still has an example or empty value")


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
