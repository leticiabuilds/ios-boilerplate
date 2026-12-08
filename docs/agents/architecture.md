# Architecture

| Path | Content |
|---|---|
| `app.config.yml` | non-secret app settings |
| `.env.dev`, `.env.prod` | keys (ignored by git) |
| `scripts/configure.py` | writes `Config/Generated.xcconfig` |
| `project.yml` | XcodeGen spec |
| `App/Sources/Flow` | `AppModel` (session and navigation), `RootView`, `ActionRunner` |
| `App/Sources/Features` | one folder per screen |
| `App/Resources` | String Catalog |
| `App/Sources/Config` | `AppConfig`, the typed settings |
| `App/Sources/Services` | protocols, demo services, `Supabase/`, `RevenueCat/`, offline cache |
| `supabase/` | migrations, access tests, Edge Functions |
| `AppTests` | Swift Testing tests |

Data flow: `app.config.yml` + `.env.<env>` → xcconfig → Info.plist → `AppConfig`.

Services live in `Services/{Supabase,RevenueCat,Analytics,Ads,Notifications}`. `Widgets/` is the widget
extension and `App/Shared` is compiled into both.

## Common errors

| Symptom | Fix |
|---|---|
| `Invalid app configuration` at launch | check `app.config.yml`, then `make generate` |
| Simulator not found | `make test SIM="<name from xcrun simctl list devices>"` |
| New file missing from the build | `make generate` |
| `make test` ends with `TEST FAILED` | the failing tests are listed below it; the details are in `build/TestResults.xcresult` |
