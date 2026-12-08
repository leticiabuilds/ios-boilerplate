-- Calls the send-push function every minute.
-- Does nothing until the "project_url" and "push_secret" Vault secrets exist.
create extension if not exists pg_cron;
create extension if not exists pg_net;

select cron.schedule('send-push', '* * * * *', $job$
  select net.http_post(
    url := url.decrypted_secret || '/functions/v1/send-push',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', secret.decrypted_secret),
    body := '{}'::jsonb
  )
  from vault.decrypted_secrets url, vault.decrypted_secrets secret
  where url.name = 'project_url' and secret.name = 'push_secret'
    and exists (select 1 from public.notifications where sent_at is null and send_at <= now());
$job$);
