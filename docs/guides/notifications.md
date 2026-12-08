# Notifications

## What it is

- **Local:** a daily reminder scheduled on the phone (Profile).
- **Push:** a row in `notifications` is delivered by the `send-push` function through APNs. A schedule runs every minute.

## Set up

1. In the Apple Developer portal, enable Push Notifications for the bundle id and create an APNs key (.p8).
2. Set `APNS_KEY_ID` and `APNS_KEY_PATH` in `.env.server.<env>` and run `make deploy-backend`.
3. Create the Vault secrets once (see [backend](backend.md)).

The app registers the device after the person allows notifications.

## Change

- Reminder text and schedule: `App/Sources/Features/Profile/ReminderSection.swift`.
- Send a campaign (needs `SUPABASE_SERVICE_ROLE_KEY`):

```sh
make push ENV=prod ARGS='--title "Hi" --body "News" --all'        # counts recipients
make push ENV=prod ARGS='--title "Hi" --body "News" --all --yes'  # sends
```

- Add `--url boilerplate://profile` to open a screen on tap.
- Schedule for later: set `send_at` on the row.

## Remove

Delete `ReminderSection` from `ProfileView`, the `aps-environment` entitlement in `project.yml` and the `send-push` function.

## Test

On a real device. Debug builds use Apple's sandbox; TestFlight and App Store builds use production.
Failures are in the `send-push` function logs. Each notification is attempted once.
Up to 500 are sent per minute.
