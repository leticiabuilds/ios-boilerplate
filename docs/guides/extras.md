# Deep links, review prompt, support

## What it is

- `<url_scheme>://home`, `://profile`, `://paywall`
- An App Store review request on the third visit, once per version
- "Contact support" in Profile, using `support_email`

## Set up

`url_scheme` and `support_email` in `app.config.yml`.

## Change

Add a case to `App/Sources/Flow/DeepLink.swift` and handle it in `MainView`. Universal Links need a
domain and are not included.

## Remove

Delete the `.task` that uses `ReviewPrompt` in `MainView`.

## Test

With the app signed in: `xcrun simctl openurl "iPhone 17" <url_scheme>://profile`, using the simulator that
runs the app (`booted` picks any of them when more than one is on). iOS asks whether to open the app: tap Open.
