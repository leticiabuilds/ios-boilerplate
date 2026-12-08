# Subscriptions (RevenueCat)

## What it is

Purchases through RevenueCat, with a plain SwiftUI paywall. Plans come from the current offering.

## Set up

1. Accept the Paid Apps agreement and create the subscriptions in App Store Connect.
2. In RevenueCat, add the app, the products, an offering and an entitlement named as `entitlement_id`.
3. In App Store Connect (Users and Access > Integrations > In-App Purchase), generate an In-App Purchase
   Key. In RevenueCat, upload its `.p8` file and the Issuer ID to the app. Without it purchases fail.
4. Put the public Apple key in `REVENUECAT_API_KEY`.
5. Add a webhook to `https://<project-ref>.supabase.co/functions/v1/revenuecat-webhook`, with
   `REVENUECAT_WEBHOOK_SECRET` as the Authorization header. Check which RevenueCat plan includes webhooks.

**To try purchases before the products exist:** use the Test Store key of your RevenueCat project
(`test_...`) in `.env.dev`, and set `entitlement_id` to the identifier of its entitlement. Never use it in
`.env.prod`: a release build crashes with it, and `make release` refuses it.

## Change

- Design: `App/Sources/Features/Paywall/PaywallView.swift`. Keep the price, the billing period, the renewal
  terms, restore and the legal links visible: App Review requires them.
- Free trial or introductory price: the template does not show it. If you add one, say on the paywall how
  long it lasts and what is charged after it.
- When it appears: `paywall_mode`.
- Lock a feature: check `model.isSubscriber`. See `HomeView`.

The app trusts RevenueCat for access. The `subscriptions` table is for server-side checks.

## Remove

`paywall_mode: freemium` and no locked features means the paywall is never shown.

## Test

With a sandbox Apple account on a device: buy, reinstall, restore.
