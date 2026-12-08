# Configuration

## What it is

Nothing specific to one app or account is written in the code.

## Set up

1. Run `make setup`.
2. Edit `app.config.yml`.
3. Put your keys in `.env.dev` and `.env.prod`. See `.env.example`.
4. Run `make doctor` until the only warnings left are about services you do not use, and `app_store_id`
   until the app exists in App Store Connect.

## Change

| Key in `app.config.yml` | Meaning |
|---|---|
| `app_name` | name of the app |
| `display_name` | name under the icon; empty uses `app_name` |
| `bundle_id` | app identifier |
| `apple_team_id` | Apple Developer team, needed to run on a device |
| `url_scheme` | scheme for links such as `boilerplate://` |
| `support_email` | support contact |
| `paywall_mode` | `dismissible`, `hard` or `freemium` |
| `login_required` | `true` or `false` |
| `entitlement_id` | RevenueCat entitlement that unlocks paid features |
| `app_store_id` | numeric Apple ID, for the update button and TikTok |
| `tracking_prompt` | `on_launch`, `after_onboarding` or `never` |

Web addresses go in `.env.<env>`: `TERMS_URL` and `PRIVACY_URL`, the legal pages linked in the app.

Switch environments with `make build ENV=prod`.

Each service is real when its keys are filled in, and a demo otherwise. Server secrets go in
`.env.server.<env>`, which is never compiled into the app. See [backend](backend.md).

To add a new setting, follow the [recipe](../agents/recipes.md).

## Remove

Do not remove keys: `scripts/configure.py` requires all of them.

## Test

`make test` checks that the generated settings load.
