# Backend (Supabase)

## What it is

Database, sign in, file storage and server functions. Use one Supabase project per app and per environment.

| Table | Content | The app can |
|---|---|---|
| `profiles` | name and avatar | read and update its own |
| `devices` | push tokens | register, read and delete its own |
| `subscriptions` | written by the RevenueCat webhook | read its own |
| `notifications` | push queue | read its own |

| Function | Does |
|---|---|
| `delete-account` | revokes Sign in with Apple, removes files and the account |
| `send-push` | delivers pending notifications through APNs |
| `revenuecat-webhook` | keeps `subscriptions` up to date |

## Set up

1. Create a project at supabase.com.
2. Put `SUPABASE_URL` in `.env.dev`, and the publishable key (`sb_publishable_...`) in `SUPABASE_ANON_KEY`.
3. Copy `.env.server.example` to `.env.server.dev` and fill it in.
4. Run `supabase login`, check that `supabase projects list` shows your project (the CLI may be signed in to
   another account), then `make deploy-backend`.
5. First deploy only, in the SQL editor, so that the schedule can call `send-push`:

```sql
select vault.create_secret('https://<project-ref>.supabase.co', 'project_url');
select vault.create_secret('<same value as PUSH_SECRET>', 'push_secret');
```

6. If `login_required` is `false`, enable anonymous sign-ins in Authentication settings.

## Change

Add a migration with `supabase migration new <name>`. Never edit one that was already deployed.

## Remove

Leave `SUPABASE_URL` empty to run with demo data.

## Test

`make test-backend` (needs Docker) runs the access rules and the functions locally.
**It erases the local database** of this project (`supabase db reset`); hosted projects are not touched.
It leaves the local Supabase running: stop it with `supabase stop`.
