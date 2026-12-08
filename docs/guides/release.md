# Publishing

## What it is

`make beta` uploads to TestFlight. `make release` also uploads the store texts. Submitting for review
is done by hand in App Store Connect.

Both always use the production environment and refuse to run while the app has empty required keys,
demo keys, example values or the placeholder icon. `make release` also refuses `TODO` store texts.

## Set up

1. In [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/identifiers/list),
   register `<bundle_id>` (Sign in with Apple, Push Notifications, App Groups) and `<bundle_id>.widgets`
   (App Groups), if they are not there yet. Both use the group `group.<bundle_id>`. Then create the app in
   App Store Connect and put its numeric Apple ID in `app_store_id`.
2. Create an App Store Connect API key. Set `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH` in `.env.server.prod`.
3. Sign in to your Apple account in Xcode once.
4. `brew install fastlane`.

## Store texts

Fill in the files in `fastlane/metadata/<language>/` (`en-US`, `pt-BR`, `es-ES`):

| File | Limit |
|---|---|
| `name.txt` | 30 characters |
| `subtitle.txt` | 30 characters |
| `keywords.txt` | 100 characters, comma separated |
| `description.txt` | 4000 characters. With subscriptions, include a link to your terms of use |
| `release_notes.txt` | 4000 characters |
| `support_url.txt`, `privacy_url.txt` | web addresses |

## Before submitting for review

`make release` does not do these. In App Store Connect:

- [ ] App Information: category, age rating, content rights
- [ ] Pricing and Availability: price and countries
- [ ] App Privacy: answers that match `App/Resources/PrivacyInfo.xcprivacy`
- [ ] Screenshots, in the sizes of Apple's
      [screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications/)
- [ ] The build, selected on the version page
- [ ] App Review Information: your contact, and notes saying how to sign in (the reviewer can use Sign in
      with Apple) and where the paid features are
- [ ] Subscriptions: each one complete, with its review screenshot. The first ones must be added to the
      version page, under In-App Purchases and Subscriptions, and submitted together with the app
- [ ] Business: Paid Apps agreement active, and trader status if you sell in the European Union

## Change

- Version: `MARKETING_VERSION` in `project.yml`. The build number is the date and time.
- Icon: replace `App/Resources/Assets.xcassets/AppIcon.appiconset/icon.png` (1024 px, no transparency).
- Privacy manifest: `App/Resources/PrivacyInfo.xcprivacy` must match what your app really collects.

## Remove

Not applicable.

## Test

`make beta`, then install from TestFlight.
