# Paid acquisition (Meta, TikTok, Apple Ads)

## What it is

Meta and TikTok learn about install, trial start and purchase, and nothing else.
Apple Ads attribution goes through RevenueCat and needs no permission.

## Set up

- Meta: `META_APP_ID`, `META_CLIENT_TOKEN`.
- TikTok: `TIKTOK_APP_ID`, `TIKTOK_ACCESS_TOKEN` and `app_store_id`.
- `tracking_prompt` chooses when to ask for tracking permission.
- Set `NSPrivacyTracking` to true in `App/Resources/PrivacyInfo.xcprivacy` and declare tracking in
  App Store Connect privacy answers.

Renewals and trial conversions happen outside the app and are not reported by this code.

## Change

`App/Sources/Services/Ads/AdService.swift`.

## Remove

Empty keys stop the SDKs from starting. To remove them from the binary, delete the `Facebook` and
`TikTok` packages in `project.yml`, the code in `AdService.swift` that imports them, and the tracking
usage text.

The Meta SDK is pinned to 18.1.1: version 19 does not compile with Xcode 26.2.

## Test

With test keys on a device, check each network's event testing tool.
