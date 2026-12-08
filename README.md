# iOS app boilerplate

Start a new iOS app quickly, without setting everything up again each time.

Login, subscriptions, database, notifications, widgets, analytics and publishing are already wired.
For each new app you copy the project, fill in your settings and keys, and spend your time on what
makes that app different. It is a SwiftUI starting point with no visual identity.

## Requirements

### To run the app on the simulator

No account or API key is needed.

| Requirement | Notes |
|---|---|
| A Mac with Xcode 26 | Tested with Xcode 26.2. Open it once and accept the license. |
| An iOS simulator | The commands use "iPhone 17". For another one: `make run SIM="iPhone 17 Pro"`. |
| [Homebrew](https://brew.sh) | `make setup` uses it to install XcodeGen. |
| `make`, `git`, `python3` | Included in Apple's developer tools. |
| Internet on the first build | Swift packages are downloaded. |
| Free disk space | Each app's `build/` folder takes about 6 GB. Delete it to get the space back. |

The app targets iOS 18 or later. So far it has only been tested on the iOS 26.2 simulator.

### Only for some tasks

| Task | Also needs |
|---|---|
| `make test-backend` | [Docker](https://www.docker.com) running and the Supabase CLI (`brew install supabase/tap/supabase`) |
| `make deploy-backend` | Supabase CLI and a Supabase project |
| Run on an iPhone | An iPhone with iOS 18 or later and your Apple team ID |
| Sign in with Apple, push, TestFlight, App Store | A paid Apple Developer Program membership |
| `make beta`, `make release` | `brew install fastlane` |

### Services, each optional until you configure it

| Service | Used for |
|---|---|
| Supabase | database, accounts, photos, push |
| Google Cloud | Sign in with Google |
| RevenueCat | subscriptions |
| PostHog | analytics and feature flags |
| Sentry | crash reports |
| Meta, TikTok | measuring paid ads |

## Step by step

### 1. Run it (nothing to fill in)

```sh
git clone https://github.com/leticiabuilds/ios-boilerplate.git
cd ios-boilerplate
make setup   # installs XcodeGen, creates the .env files, generates the Xcode project
make test
make run     # opens the app on the simulator
```

Without keys the app runs in demo mode: login and purchases are simulated and kept in memory only, so after
a restart you are signed out and not subscribed.

### 2. Create your app

```sh
make new-app ARGS='--name "My App" --bundle-id com.company.myapp --dir ../my-app'
cd ../my-app
make setup
```

Do the next steps inside your app's folder, not in the boilerplate.

### 3. App settings: `app.config.yml` (not secret)

| Key | Before publishing | What to put |
|---|---|---|
| `app_name`, `bundle_id` | **Required** | filled in by `new-app` |
| `display_name` | Optional | short name under the icon, when `app_name` is long |
| `apple_team_id` | **Required** (also to run on an iPhone) | Apple Developer team ID |
| `support_email` | **Required** | where people ask for help |
| `url_scheme` | Has a value | scheme of links such as `myapp://home` |
| `paywall_mode` | Has a value | `dismissible`, `hard` or `freemium` |
| `login_required` | Has a value | `true` or `false` |
| `entitlement_id` | Has a value | must match the entitlement in RevenueCat |
| `tracking_prompt` | Has a value | `on_launch`, `after_onboarding` or `never` |
| `app_store_id` | Optional | for the forced update button and TikTok |

### 4. App keys: `.env.dev` and `.env.prod`

`make setup` creates both files if they are missing. An empty key leaves
that service off or simulated.

| Key | Needed? | Guide |
|---|---|---|
| `TERMS_URL`, `PRIVACY_URL` | **Required** to publish | [Configuration](docs/guides/configuration.md) |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | **Required** | [Backend](docs/guides/backend.md) |
| `REVENUECAT_API_KEY` | **Required** | [Subscriptions](docs/guides/subscriptions.md) |
| `GOOGLE_IOS_CLIENT_ID` | **Required** with login on: the Google button fails without it | [Sign in](docs/guides/sign-in.md) |
| `POSTHOG_API_KEY`, `POSTHOG_HOST` | Optional | [Analytics](docs/guides/analytics.md) |
| `SENTRY_DSN` | Optional | [Analytics](docs/guides/analytics.md) |
| `META_APP_ID`, `META_CLIENT_TOKEN` | Optional | [Paid ads](docs/guides/ads.md) |
| `TIKTOK_APP_ID`, `TIKTOK_ACCESS_TOKEN` | Optional | [Paid ads](docs/guides/ads.md) |

### 5. Server secrets: `.env.server.dev` and `.env.server.prod`

`make setup` creates both. They are never compiled into the app.

| Key | Needed for |
|---|---|
| `SUPABASE_PROJECT_REF` | **Required** to deploy the backend |
| `REVENUECAT_WEBHOOK_SECRET`, `PUSH_SECRET` | **Required** to deploy. Generate with `openssl rand -hex 32` |
| `APPLE_SIGNIN_KEY_ID`, `APPLE_SIGNIN_KEY_PATH` | **Required** with Sign in with Apple: without them those accounts cannot be deleted |
| `APNS_KEY_ID`, `APNS_KEY_PATH` | push notifications |
| `SUPABASE_SERVICE_ROLE_KEY` | `make push` |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH` | `make beta`, `make release` (in `.env.server.prod`) |
| `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT` | Optional: readable crash reports |

### 6. Deploy the backend

```sh
supabase login
make deploy-backend            # ENV=prod for production
```

On the first deploy, also create the two Vault secrets described in the [backend guide](docs/guides/backend.md).

### 7. Check and run

```sh
make doctor   # 0 errors; the warnings list what is still empty or an example
make run
```

To run on an iPhone, open `App.xcodeproj` in Xcode, choose the phone and press Run.

### 8. Publish

Replace the icon, then `make beta` for TestFlight. For the App Store, fill in the store texts in
`fastlane/metadata/` and finish the listing in App Store Connect. [Publishing](docs/guides/release.md) has
every step; also see the [new app checklist](docs/guides/new-app.md).

## What is inside

| Area | Included |
|---|---|
| Screens | get started, onboarding placeholder, paywall, login, Home, Profile, forced update |
| Accounts | Sign in with Apple and Google, optional login (anonymous session), sign out, account deletion |
| Subscriptions | RevenueCat, SwiftUI paywall (`dismissible`, `hard`, `freemium`), restore, manage, locked feature example, webhook |
| Data | Postgres tables with row level security, offline read cache |
| Photos | library and camera, resized, private storage |
| Notifications | daily local reminder, push through APNs, scheduled sending, campaign command |
| Widgets | home screen and lock screen, sharing data with the app |
| Analytics | PostHog events and feature flags, Sentry crash reports |
| Paid ads | Meta, TikTok and Apple Ads attribution, tracking permission |
| Extras | deep links, App Store review request, support link, terms and privacy links |
| Languages | English, Portuguese (Brazil), Spanish; follows the phone or the choice made in Profile; missing-translation check |
| Publishing | TestFlight and App Store through fastlane, privacy manifest, store text folders |
| Tooling | one config file, `make` commands, `new-app` script, demo mode, docs for people and agents |

## Stack

| Layer | Technology |
|---|---|
| App | Swift 6, SwiftUI, Observation, WidgetKit, iOS 18+, iPhone |
| Project | XcodeGen, Swift Package Manager |
| Backend | Supabase: Postgres, Auth, Storage, Edge Functions (TypeScript on Deno), pg_cron |
| Subscriptions | RevenueCat 5.107.0 |
| Auth SDKs | supabase-swift 2.55.8, GoogleSignIn 10.1.0, AuthenticationServices |
| Analytics and crashes | PostHog 4.3.0, Sentry 9.36.1 |
| Ads | Meta SDK 18.1.1, TikTok Business SDK 1.7.2 |
| Tests | Swift Testing, pgTAP |
| Tooling | Make, Python 3, fastlane |

## Folders

| Path | Content |
|---|---|
| `App/` | app code, resources, code shared with widgets |
| `Widgets/` | widget extension |
| `supabase/` | migrations, database tests, Edge Functions |
| `scripts/` | configuration, checks, new app, deploy, push, release |
| `fastlane/` | upload lanes and store texts |
| `docs/` | `guides/` for people, `agents/` for AI agents |
| `AppTests/` | tests of the app flow and settings |

## Documentation

- [Guides](docs/guides/README.md): how to configure and change each part
- [AGENTS.md](AGENTS.md): instructions for AI agents

## Contributing

Contributions are welcome.

1. Open an issue first for new features or dependencies.
2. Fork, create a branch and make your change.
3. Run `make test` and `make doctor` (and `make test-backend` for backend changes).
4. Open a pull request and fill in the template. Only the maintainer approves changes to `main`.

Read [CONTRIBUTING.md](CONTRIBUTING.md) for the rules. Report vulnerabilities as described in
[SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE)
