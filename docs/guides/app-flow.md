# App flow and languages

## What it is

Get started → onboarding → paywall → login → Home and Profile.

| Case | Behavior |
|---|---|
| "I already have an account" | goes straight to login |
| Subscriber | never sees the paywall |
| `paywall_mode: dismissible` | paywall after onboarding, can be closed |
| `paywall_mode: hard` | cannot be closed, also shown after login to non-subscribers |
| `paywall_mode: freemium` | only shown when a locked feature is tapped |
| `login_required: false` | no login screen; an anonymous session is used |

## Set up

Nothing to set up. In demo mode (no keys), sign-in and purchases are forgotten when the app restarts.

UI text is written in English and translated to `pt-BR` and `es` in
`App/Resources/Localizable.xcstrings`.

The app follows the phone's language. People can pick another one in Profile ("Automatic" goes back
to the phone's). Screens and widgets change at once; system screens, such as the photo picker and
permission dialogs, follow after the app restarts. Push notifications sent by the server are not translated.

## Change

- Onboarding: replace `App/Sources/Features/Onboarding/OnboardingView.swift` and call `completeOnboarding()` at the end.
- Rules between screens: `App/Sources/Flow/AppModel.swift`.
- Text: edit the String Catalog in Xcode.

## Remove

To drop a language, remove it from `CFBundleLocalizations` in `project.yml`, from `LANGUAGES` in
`scripts/strings.py` and from the String Catalog.

## Test

`make test` covers the main transitions. `make doctor` reports missing translations.
