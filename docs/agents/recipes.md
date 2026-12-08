# Recipes

## Add a setting

Web addresses and keys go in `.env.example` instead: follow `TERMS_URL` through `project.yml` and `AppConfig`.

Example: `tagline`, which becomes `APP_TAGLINE` in the xcconfig and `AppTagline` in Info.plist.
Keys starting with `app_` or `apple_` are only upper-cased (`app_store_id` → `APP_STORE_ID`);
`bundle_id` → `APP_BUNDLE_ID`; every other key gets the `APP_` prefix.

1. `app.config.yml`: `tagline: Train every week`.
2. `scripts/configure.py`: add it to `APP_KEYS` (and to `CHOICES` or `PATTERNS` if it has a fixed format).
3. `project.yml`, under the app's `info.properties`: `AppTagline: $(APP_TAGLINE)`.
4. `AppConfig`: add the property. Required values use `string(...)` or `url(...)`; ones that may be empty use `optional(...)`.
5. Required values also go in `AppTests/ConfigFixture.swift`.
6. If `new-app` should accept it as a parameter, add it to `OPTIONS` in `scripts/new_app.py`.
7. Document it in [configuration](../guides/configuration.md) and run `make test`.

`make release` already refuses any value containing `example.com`.

## Add a screen

1. Create `App/Sources/Features/<Name>/<Name>View.swift`.
2. Link to it from `HomeView` or `ProfileView` with a `NavigationLink` (both already have a `NavigationStack`).
   Only add a `Route` case if it replaces the whole window.
3. Read state with `@Environment(AppModel.self)`. Call services through `model.services`.
4. Wrap user-started async work in `ActionRunner` and apply `.actionState(action)`.
5. Add each new string to `App/Resources/Localizable.xcstrings`, under `strings`:

   ```json
   "About": {
     "localizations": {
       "es": { "stringUnit": { "state": "translated", "value": "Acerca de" } },
       "pt-BR": { "stringUnit": { "state": "translated", "value": "Sobre" } }
     }
   }
   ```
6. Run `make test` and `make doctor`.

## Add a table

1. `supabase migration new <name>`.
2. Create the table, enable row level security, add policies and grants.
3. Add cases to `supabase/tests/rls.test.sql` (update `plan(n)`).
4. Add a service protocol, a demo implementation and a Supabase one.
5. Run `make test-backend` and `make test`.

## Add a notification

- Local: add a method to `NotificationService` (and its demo), call it after `model.enableNotifications()`.
- Push: insert a row in `notifications` from an Edge Function. Never from the app.

## Add a widget

1. Add fields to `WidgetData` and write them from the app.
2. Add a `Widget` in `Widgets/` and group them in a `WidgetBundle` marked `@main`.
3. New strings go in the String Catalog. Run `make test` and `make doctor`.

## Add a language

1. Add the code to `CFBundleLocalizations` in `project.yml` and to `LANGUAGES` in `scripts/strings.py`.
2. Translate every key in `App/Resources/Localizable.xcstrings`.
3. Run `make doctor`.

The language picker in Profile lists the new one by itself. Text built outside a SwiftUI view must use
`String(localized:bundle: AppLanguage.bundle(for:))`.
