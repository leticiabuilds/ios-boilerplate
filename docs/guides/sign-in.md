# Sign in and account deletion

## What it is

Native Sign in with Apple and Google, with sessions kept by Supabase.

## Set up

**Apple**
1. Set `apple_team_id` and `bundle_id` in `app.config.yml`.
2. In the Apple Developer portal, enable "Sign in with Apple" for the bundle id.
3. In Supabase, enable the Apple provider and add the bundle id to its client IDs. Native sign in needs no
   secret key there.
4. Create a Sign in with Apple key (.p8). Set `APPLE_SIGNIN_KEY_ID` and `APPLE_SIGNIN_KEY_PATH` in `.env.server.<env>`.
   Without them, people who signed in with Apple cannot delete their account.

**Google**
1. In Google Cloud, create an OAuth client of type iOS for the bundle id.
2. Put its client ID in `GOOGLE_IOS_CLIENT_ID`.
3. In Supabase, enable the Google provider and add that client ID.

## Change

`App/Sources/Services/Supabase/SupabaseAuthService.swift`. If you restyle the buttons, follow Apple's
and Google's button guidelines, or App Review may reject the app.

Turning `login_required` on in an app that ran without it does not sign anyone out: people keep their
anonymous session until they sign out.

## Remove

`login_required: false` removes the login screen. Apple may reject mandatory login in an app without
account-based features (App Review Guideline 5.1.1).

## Test

On a real device: sign in with each provider, close and reopen the app, sign out, delete the account
and check that the user is gone in Supabase.
