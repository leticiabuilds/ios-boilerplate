#!/usr/bin/env python3
"""Prints how many tests passed, from the result bundle that `make test` writes."""
import json
import subprocess

from configure import ROOT

BUNDLE = ROOT / "build" / "TestResults.xcresult"

if not BUNDLE.exists():
    print("No test results: the build failed before the tests ran.")
else:
    output = subprocess.run(["xcrun", "xcresulttool", "get", "test-results", "summary", "--path", str(BUNDLE)],
                            capture_output=True, text=True, check=True).stdout
    summary = json.loads(output)
    print(f"Tests {summary['result']}: {summary['passedTests']} passed, {summary['failedTests']} failed, "
          f"{summary['skippedTests']} skipped.")
    for failure in summary.get("testFailures", []):
        print(f"  {failure['testName']}: {failure['failureText']}")
