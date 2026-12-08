#!/usr/bin/env python3
"""End-to-end check of the Edge Functions against the local Supabase stack."""
import json
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request

from configure import ROOT

WEBHOOK_SECRET, PUSH_SECRET = "local-webhook-secret", "local-push-secret"


def call(url, method="POST", body=None, headers=None):
    request = urllib.request.Request(
        url, method=method, data=None if body is None else json.dumps(body).encode(),
        headers={"Content-Type": "application/json", **(headers or {})})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return response.status, response.read().decode()
    except urllib.error.HTTPError as error:
        return error.code, error.read().decode()


def check(label, condition, detail=""):
    print(("ok   " if condition else "FAIL ") + label + ("" if condition else f": {detail}"))
    if not condition:
        sys.exit(1)


def main():
    status = subprocess.run(["supabase", "status", "-o", "json"], cwd=ROOT, capture_output=True, text=True)
    if status.returncode != 0:
        sys.exit("error: local Supabase is not running. Run: supabase start")
    local = json.loads(status.stdout[status.stdout.index("{"):])
    api, anon, service = local["API_URL"], local["ANON_KEY"], local["SERVICE_ROLE_KEY"]
    admin = {"apikey": service, "Authorization": f"Bearer {service}"}

    # A throwaway key, only so that the APNs token can be signed.
    key = subprocess.run("openssl ecparam -name prime256v1 -genkey -noout | openssl pkcs8 -topk8 -nocrypt",
                         shell=True, capture_output=True, text=True, check=True).stdout
    with tempfile.NamedTemporaryFile("w", suffix=".env") as env:
        env.write(f"REVENUECAT_WEBHOOK_SECRET={WEBHOOK_SECRET}\nPUSH_SECRET={PUSH_SECRET}\n"
                  f"APNS_KEY_ID=TEST\nAPPLE_TEAM_ID=TEST\nAPPLE_BUNDLE_ID=com.example.boilerplate\n"
                  f'APNS_PRIVATE_KEY="{key.strip().replace(chr(10), chr(92) + "n")}"\n')
        env.flush()
        server = subprocess.Popen(["supabase", "functions", "serve", "--env-file", env.name], cwd=ROOT,
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            functions = f"{api}/functions/v1"
            for _ in range(60):
                time.sleep(2)
                if call(f"{functions}/send-push")[0] == 401:
                    break
            run(api, anon, admin, functions)
        finally:
            server.terminate()


def run(api, anon, admin, functions):
    code, text = call(f"{api}/auth/v1/signup", body={}, headers={"apikey": anon})
    check("anonymous sign in", code == 200, text)
    session = json.loads(text)
    user, token = session["user"]["id"], session["access_token"]
    rows = f"{api}/rest/v1/subscriptions?user_id=eq.{user}&select=is_active"

    event = {"event": {"type": "INITIAL_PURCHASE", "app_user_id": user, "entitlement_ids": ["pro"],
                       "product_id": "monthly", "event_timestamp_ms": int(time.time() * 1000),
                       "expiration_at_ms": int((time.time() + 3600) * 1000)}}
    hook = f"{functions}/revenuecat-webhook"
    check("webhook rejects a missing secret", call(hook, body=event)[0] == 401)
    code, text = call(hook, body=event, headers={"Authorization": WEBHOOK_SECRET})
    check("webhook accepts the secret", code == 200, text)
    check("subscription is saved", json.loads(call(rows, "GET", headers=admin)[1]) == [{"is_active": True}])

    stale = {"event": {**event["event"], "type": "EXPIRATION", "event_timestamp_ms": 1000}}
    call(hook, body=stale, headers={"Authorization": WEBHOOK_SECRET})
    check("older event is ignored", json.loads(call(rows, "GET", headers=admin)[1]) == [{"is_active": True}])

    call(f"{api}/rest/v1/notifications", body={"user_id": user, "title": "t", "body": "b"}, headers=admin)
    push = f"{functions}/send-push"
    check("push rejects a missing secret", call(push)[0] == 401)
    code, text = call(push, headers={"x-push-secret": PUSH_SECRET})
    check("pending notification is processed", code == 200 and json.loads(text)["notifications"] >= 1, text)
    code, text = call(push, headers={"x-push-secret": PUSH_SECRET})
    check("it is not sent twice", code == 200 and json.loads(text)["notifications"] == 0, text)

    many = [{"user_id": user, "title": "t", "body": "b"}] * 1100
    call(f"{api}/rest/v1/notifications", body=many, headers=admin)
    batches = [json.loads(call(push, headers={"x-push-secret": PUSH_SECRET})[1])["notifications"] for _ in range(4)]
    check("a large campaign is sent in batches without losing any", batches == [500, 500, 100, 0], batches)
    code, text = call(f"{api}/rest/v1/apns_token?select=token", "GET", headers={"apikey": anon})
    check("the Apple token is private", code != 200, text)

    delete = f"{functions}/delete-account"
    check("delete needs a signed-in user", call(delete, headers={"Authorization": f"Bearer {anon}"})[0] == 401)
    code, text = call(delete, body={}, headers={"Authorization": f"Bearer {token}", "apikey": anon})
    check("account is deleted", code == 204, text)
    check("its rows are gone", json.loads(call(rows, "GET", headers=admin)[1]) == [])


if __name__ == "__main__":
    main()
