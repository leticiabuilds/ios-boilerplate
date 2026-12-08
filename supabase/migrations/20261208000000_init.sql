-- Every table has RLS: people only reach their own rows.
-- The service role (Edge Functions) bypasses RLS.

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  avatar_path text,
  created_at timestamptz not null default now()
);

create table public.devices (
  token text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  environment text not null check (environment in ('sandbox', 'production')),
  updated_at timestamptz not null default now()
);
create index devices_user_id on public.devices (user_id);

create table public.subscriptions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  is_active boolean not null,
  product_id text,
  expires_at timestamptz,
  event_at timestamptz not null
);

-- A new row here is a push notification waiting to be sent.
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null,
  body text not null,
  url text,
  send_at timestamptz not null default now(),
  sent_at timestamptz
);
create index notifications_pending on public.notifications (send_at) where sent_at is null;

alter table public.profiles enable row level security;
alter table public.devices enable row level security;
alter table public.subscriptions enable row level security;
alter table public.notifications enable row level security;

create policy "read own profile" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "update own profile" on public.profiles
  for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "read own devices" on public.devices
  for select to authenticated using (user_id = (select auth.uid()));
create policy "delete own devices" on public.devices
  for delete to authenticated using (user_id = (select auth.uid()));
create policy "read own subscription" on public.subscriptions
  for select to authenticated using (user_id = (select auth.uid()));
create policy "read own notifications" on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));

grant select, update on public.profiles to authenticated;
grant select, delete on public.devices to authenticated;
grant select on public.subscriptions, public.notifications to authenticated;
grant all on public.profiles, public.devices, public.subscriptions, public.notifications to service_role;

create function public.create_profile() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, new.raw_user_meta_data ->> 'full_name');
  return new;
end;
$$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.create_profile();

-- A function, because a token may move from one account to another on the same phone.
create function public.register_device(device_token text, device_environment text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;
  insert into public.devices (token, user_id, environment)
  values (device_token, auth.uid(), device_environment)
  on conflict (token) do update
    set user_id = excluded.user_id, environment = excluded.environment, updated_at = now();
end;
$$;
revoke execute on function public.register_device(text, text) from public, anon;
grant execute on function public.register_device(text, text) to authenticated;

-- Takes up to batch_size pending notifications and marks them, so no two runs send the same one.
create function public.claim_notifications(batch_size int) returns setof public.notifications
language sql security definer set search_path = '' as $$
  update public.notifications set sent_at = now()
  where id in (
    select id from public.notifications
    where sent_at is null and send_at <= now()
    order by send_at
    limit batch_size
    for update skip locked
  )
  returning *;
$$;
revoke execute on function public.claim_notifications(int) from public, anon, authenticated;
grant execute on function public.claim_notifications(int) to service_role;

-- Apple rejects provider tokens that change too often, so one is reused between runs.
create table public.apns_token (
  id boolean primary key default true check (id),
  token text not null,
  issued_at timestamptz not null
);
alter table public.apns_token enable row level security;
revoke all on public.apns_token from anon, authenticated;
grant all on public.apns_token to service_role;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 5242880, array['image/jpeg']);

-- Files live in a folder named after the user id.
create policy "own avatar" on storage.objects
  for all to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
