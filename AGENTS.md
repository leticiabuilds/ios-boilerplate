# Agent instructions

SwiftUI iOS 18 boilerplate. Everything in this folder is public and written in English.

## Goal

Start new iOS apps quickly, without configuring everything again. Keep it generic and simple to change.

## Setup, step by step

1. `make setup`, `make test`, `make run`. Needs nothing filled in: without keys the app runs in demo mode.
2. New app: `make new-app ARGS='--name "My App" --bundle-id com.company.myapp --dir ../my-app'`
   (also `--display-name`, `--team-id`, `--url-scheme`, `--terms-url`, `--privacy-url`, `--support-email`, `--paywall-mode`,
   `--login-required`). Work inside the new folder from here on.
3. `app.config.yml`. Required before publishing: `app_name`, `bundle_id`, `apple_team_id`,
   `support_email`. With working defaults: `url_scheme`, `paywall_mode`, `login_required`,
   `entitlement_id`, `tracking_prompt`. Optional: `display_name`, `app_store_id`.
4. `.env.dev` and `.env.prod`, both made by `make setup` (never copy over a filled one).
   Required: `TERMS_URL`, `PRIVACY_URL` (to publish), `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `REVENUECAT_API_KEY`, and `GOOGLE_IOS_CLIENT_ID` when
   login is on. Optional: `POSTHOG_API_KEY`, `POSTHOG_HOST`, `SENTRY_DSN`, `META_APP_ID`,
   `META_CLIENT_TOKEN`, `TIKTOK_APP_ID`, `TIKTOK_ACCESS_TOKEN`.
5. `.env.server.<env>` (copy `.env.server.example`).
   To deploy: `SUPABASE_PROJECT_REF`, `REVENUECAT_WEBHOOK_SECRET`, `PUSH_SECRET`.
   Per feature: `APPLE_SIGNIN_KEY_ID` and `APPLE_SIGNIN_KEY_PATH` (required with Sign in with Apple, for
   account deletion), `APNS_KEY_ID` and `APNS_KEY_PATH` (push), `SUPABASE_SERVICE_ROLE_KEY` (`make push`),
   `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH` (publishing). Optional: `SENTRY_AUTH_TOKEN`,
   `SENTRY_ORG`, `SENTRY_PROJECT`.
6. Backend: `supabase login`, `make deploy-backend`, then the Vault secrets in
   [the backend guide](docs/guides/backend.md). Ask before deploying.
7. `make doctor STRICT=1` lists what is still empty (optional keys included).

Keys and accounts belong to the person: ask them to fill the `.env` files themselves. Never ask for a
secret in the chat, print it or commit it.

## Commands

| Command | Does |
|---|---|
| `make setup` | first-time setup |
| `make generate [ENV=dev\|prod]` | regenerate config and Xcode project |
| `make build` / `make test` / `make run` | build, test, run on a simulator (`SIM="iPhone 17"`) |
| `make doctor [STRICT=1]` | report errors and example values |
| `make test-backend` | database rules and functions, locally (Docker). Erases the local database |
| `make deploy-backend [ENV=]` | deploy to the real project. Ask first |
| `make new-app ARGS='...'` | create an app from this boilerplate |
| `make beta` / `make release` | upload to Apple. Ask first |
| `make push ARGS='...'` | queue a push. Without `--yes` it only counts recipients. Ask first |

Before you finish: `make test` passes and `make doctor` reports 0 errors. Warnings about example or empty values are
expected until the app is configured; `STRICT=1` is only for a configured app.

## Rules

- Never commit, merge or push without the maintainer's explicit approval. Show the changes and wait.
  One approval covers only those changes.
- Never commit keys, real identifiers or personal data. Use example values.
- Never edit `App.xcodeproj`, `App/Info.plist` or `Config/Generated.xcconfig`: they are generated.
- App code talks to external services only through the protocols in `App/Sources/Services`.
- Native SwiftUI components only. No custom styling.
- A change is complete when its tests and docs are updated.

## More

- [Architecture and file map](docs/agents/architecture.md)
- [Recipes: add a setting, screen, table, notification, widget, language](docs/agents/recipes.md)
- [Configuration](docs/guides/configuration.md)
- [New app checklist](docs/guides/new-app.md)
