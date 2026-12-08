# Analytics, crashes, flags

## What it is

PostHog for product events and feature flags, Sentry for crashes.

## Set up

Fill `POSTHOG_API_KEY`, `POSTHOG_HOST` and `SENTRY_DSN`.

## Change

- Track an event: `model.services.analytics.track("name")`. Names only: never typed text, photos or health data.
- Feature flag: `model.services.flags.isEnabled("my-flag")`.
- Force an update: create a flag called `minimum-version` whose payload is a JSON string such as `"1.2.0"`.
  Older versions then show only the update screen. Set `app_store_id` so it has a button.

## Remove

Leave the keys empty.

## Test

Complete the flow and look for `get_started`, `onboarding_completed` and `signed_in` in PostHog.
