#!/usr/bin/env python3
"""Checks that every UI string is in the String Catalog and fully translated."""
import json
import re

from configure import ROOT

CATALOG = ROOT / "App" / "Resources" / "Localizable.xcstrings"
LANGUAGES = ("pt-BR", "es")
# Calls whose first string literal is shown to the user.
LITERAL = re.compile(
    r'(?:(?<![A-Za-z])(?:Text|Button|Label|Link|NavigationLink|PhotosPicker|Section|Tab|Toggle|Picker|DatePicker|'
    r'TextField|SecureField|LabeledContent|ContentUnavailableView|navigationTitle|alert|confirmationDialog|'
    r'configurationDisplayName)\(|\.description\(|String\(localized:)\s*"((?:[^"\\]|\\.)*)"'
)


def problems():
    strings = json.loads(CATALOG.read_text())["strings"]
    found = []
    for source in sorted([*(ROOT / "App").rglob("*.swift"), *(ROOT / "Widgets").rglob("*.swift")]):
        for key in LITERAL.findall(source.read_text()):
            if "\\(" not in key and key not in strings:
                found.append(f"{source.relative_to(ROOT)}: '{key}' is not in the String Catalog")
    for key, entry in strings.items():
        for language in LANGUAGES:
            unit = entry.get("localizations", {}).get(language, {}).get("stringUnit", {})
            if unit.get("state") != "translated" or not unit.get("value"):
                found.append(f"String Catalog: '{key}' has no {language} translation")
    return found
