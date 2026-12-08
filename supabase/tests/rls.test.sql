begin;
select plan(12);

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'a@example.com', '{"full_name": "Ann"}'),
  ('00000000-0000-0000-0000-00000000000b', 'b@example.com', '{}');
insert into public.subscriptions (user_id, is_active, event_at)
  values ('00000000-0000-0000-0000-00000000000b', true, now());
insert into public.notifications (user_id, title, body)
  values ('00000000-0000-0000-0000-00000000000b', 't', 'b');

select is((select count(*) from public.profiles), 2::bigint, 'a profile is created per user');

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-00000000000a", "role": "authenticated"}';

select is((select count(*) from public.profiles), 1::bigint, 'only own profile is visible');
select is((select display_name from public.profiles), 'Ann', 'name comes from sign up');
select is_empty('select * from public.subscriptions', 'other subscriptions are hidden');
select is_empty('select * from public.notifications', 'other notifications are hidden');
select throws_ok(
  $$insert into public.subscriptions (user_id, is_active, event_at)
    values ('00000000-0000-0000-0000-00000000000a', true, now())$$,
  '42501', null, 'nobody can grant themselves a subscription');
select throws_ok(
  $$insert into public.notifications (user_id, title, body)
    values ('00000000-0000-0000-0000-00000000000b', 'x', 'y')$$,
  '42501', null, 'nobody can send notifications');
select throws_ok('select public.claim_notifications(1)', '42501', null, 'nobody can claim notifications');
select lives_ok($$select public.register_device('token-1', 'sandbox')$$, 'registers a device');
select is((select count(*) from public.devices), 1::bigint, 'sees own device');

set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-00000000000b", "role": "authenticated"}';
select is_empty('select * from public.devices', 'other devices are hidden');
select throws_ok(
  $$insert into storage.objects (bucket_id, name)
    values ('avatars', '00000000-0000-0000-0000-00000000000a/avatar.jpg')$$,
  '42501', null, 'cannot write into another folder');

select * from finish();
rollback;
