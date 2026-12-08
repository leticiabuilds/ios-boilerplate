#!/usr/bin/env python3
"""Queues a push notification. send-push delivers it within a minute."""
import argparse
import json
import sys
import urllib.error
import urllib.request

import server_env
from configure import ConfigError, load_env


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--title", required=True)
    parser.add_argument("--body", required=True)
    parser.add_argument("--url", help="deep link opened on tap")
    target = parser.add_mutually_exclusive_group(required=True)
    target.add_argument("--user", help="user id")
    target.add_argument("--all", action="store_true", help="every user with a registered device")
    parser.add_argument("--env", default="dev", choices=("dev", "prod"))
    parser.add_argument("--api-url", help="override SUPABASE_URL (local testing)")
    parser.add_argument("--yes", action="store_true", help="really send; without it only shows who would receive it")
    args = parser.parse_args()

    key = server_env.load(args.env, ("SUPABASE_SERVICE_ROLE_KEY",))["SUPABASE_SERVICE_ROLE_KEY"]
    api = args.api_url or load_env(args.env)["SUPABASE_URL"]
    if not api:
        raise ConfigError(f".env.{args.env}: fill in SUPABASE_URL")

    # Only the older keys are JWTs. The new sb_secret_ keys go in the apikey header alone.
    bearer = {"Authorization": f"Bearer {key}"} if key.startswith("eyJ") else {}

    def call(path, body=None):
        request = urllib.request.Request(
            f"{api}/rest/v1/{path}", data=None if body is None else json.dumps(body).encode(),
            headers={"apikey": key, "Content-Type": "application/json", **bearer})
        with urllib.request.urlopen(request, timeout=30) as response:
            return json.loads(response.read() or "null")

    if args.all:
        users, offset = set(), 0
        while True:
            page = call(f"devices?select=user_id&order=token&limit=1000&offset={offset}")
            if not page:
                break
            users.update(row["user_id"] for row in page)
            offset += len(page)
    else:
        users = {args.user}

    print(f"{len(users)} recipient(s) in '{args.env}'.")
    if not args.yes:
        print("Nothing sent. Add --yes to send.")
        return
    if users:
        rows = [{"user_id": u, "title": args.title, "body": args.body, "url": args.url} for u in users]
        for start in range(0, len(rows), 500):
            call("notifications", rows[start:start + 500])
        print("Queued.")


if __name__ == "__main__":
    try:
        main()
    except ConfigError as error:
        sys.exit(f"error: {error}")
    except urllib.error.URLError as error:
        detail = error.read().decode() if hasattr(error, "read") else error.reason
        sys.exit(f"error: request failed: {detail}")
