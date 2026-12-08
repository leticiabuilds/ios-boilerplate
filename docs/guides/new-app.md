# New app checklist

## 1. Create the copy

```sh
make new-app ARGS='--name "My App" --bundle-id com.company.myapp --dir ../my-app'
cd ../my-app && make setup && make test
```

The folder must not exist or be empty. Other options: `--display-name`, `--team-id`, `--url-scheme`, `--terms-url`, `--privacy-url`, `--support-email`,
`--paywall-mode`, `--login-required`.

## 2. Accounts and keys

- [ ] `app.config.yml`: `support_email`, `apple_team_id` and the other [settings](configuration.md)
- [ ] `.env.dev` and `.env.prod`: `TERMS_URL`, `PRIVACY_URL` and the keys from the guides below
- [ ] [Backend](backend.md): Supabase projects for dev and prod, `make deploy-backend`
- [ ] [Sign in](sign-in.md): Apple and Google
- [ ] [Subscriptions](subscriptions.md): App Store Connect products and RevenueCat
- [ ] [Notifications](notifications.md): APNs key
- [ ] [Widgets](widgets.md): App Group
- [ ] [Analytics](analytics.md): PostHog and Sentry
- [ ] [Paid acquisition](ads.md), if you will advertise
- [ ] `make doctor`: 0 errors, and no warning about a service you use

## 3. Make it yours

- [ ] Onboarding, Home and paywall
- [ ] Icon, store texts and privacy manifest
- [ ] Terms and privacy pages online

## 4. Verify on a real iPhone

- [ ] Sign in with Apple and with Google
- [ ] Buy and restore with a sandbox account
- [ ] Local reminder and push
- [ ] Widget follows the app
- [ ] Delete account

## 5. [Publish](release.md)
