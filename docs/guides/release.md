# Publishing

## What it is

`make beta` uploads to TestFlight. `make release` also uploads the store texts. Submitting for review
is done by hand in App Store Connect.

Both always use the production environment and refuse to run while the app has demo keys or example
values.

## Set up

1. Create the app in App Store Connect.
2. Create an App Store Connect API key. Set `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH` in `.env.server.prod`.
3. Sign in to your Apple account in Xcode once.
4. `brew install fastlane`.

## Change

- Store texts: `fastlane/metadata/<language>/`.
- Version: `MARKETING_VERSION` in `project.yml`. The build number is the date and time.
- Icon: replace `App/Resources/Assets.xcassets/AppIcon.appiconset/icon.png` (1024 px, no transparency).
- Privacy manifest: `App/Resources/PrivacyInfo.xcprivacy` must match what your app really collects,
  and so must the privacy answers in App Store Connect.

## Remove

Not applicable.

## Test

`make beta`, then install from TestFlight. Screenshots are not automated.
