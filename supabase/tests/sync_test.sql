-- Sync tests: a patient phone claims its offline-created circle and uploads
-- items, schedules, events and device health with its own ids.
-- Runs as one transaction and rolls back; success raises "ALL SYNC TESTS PASSED (rolled back)".
begin;

insert into auth.users (id, aud, role, email, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000d1', 'authenticated', 'authenticated', null, true),
  ('00000000-0000-0000-0000-0000000000d2', 'authenticated', 'authenticated', null, true);

create or replace function pg_temp.as_user(u uuid) returns void language plpgsql as $$
begin
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
end $$;
create or replace function pg_temp.ok(cond boolean, name text) returns void language plpgsql as $$
begin
  if not coalesce(cond, false) then raise exception 'FAILED: %', name; end if;
end $$;
create or replace function pg_temp.fails(sql text, name text) returns void language plpgsql as $$
begin
  execute sql;
  raise exception 'FAILED: % (no error)', name;
exception when others then
  if sqlerrm like 'FAILED:%' then raise; end if;
end $$;

-- Patient phone D1 claims its ids (twice: idempotent).
select pg_temp.as_user('00000000-0000-0000-0000-0000000000d1');
select public.claim_my_circle('0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000002', 'Me', 'fr', 'America/Toronto');
select public.claim_my_circle('0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000002', 'Me', 'fr', 'America/Toronto');
select pg_temp.ok(public.my_role('0190a000-0000-7000-8000-000000000001') = 'patient', 'claimer is the patient');
select pg_temp.ok(public.my_person_id('0190a000-0000-7000-8000-000000000001') = '0190a000-0000-7000-8000-000000000002', 'person id kept');

-- Upload with client ids; repeats are ignored (on conflict do nothing).
insert into public.items (id, circle_id, patient_id, kind, display_name, verification_method, source, priority, created_zone)
  values ('0190a000-0000-7000-8000-000000000010', '0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000002', 'prescription', 'Fictionol', 'none', 'other', 'normal', 'America/Toronto')
  on conflict (id) do update set display_name = excluded.display_name, archived_at = excluded.archived_at;
insert into public.items (id, circle_id, patient_id, kind, display_name, verification_method, source, priority, created_zone)
  values ('0190a000-0000-7000-8000-000000000010', '0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000002', 'prescription', 'Fictionol', 'none', 'other', 'normal', 'America/Toronto')
  on conflict (id) do update set display_name = excluded.display_name, archived_at = now();
select pg_temp.ok((select archived_at is not null from public.items where id = '0190a000-0000-7000-8000-000000000010'), 'item upsert updates archive');
insert into public.schedules (id, circle_id, item_id, version, pattern, locked_pattern, times, time_zone, effective_from)
  values ('0190a000-0000-7000-8000-000000000011', '0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000010', 1, 'daily_times', false, '{08:00}', 'America/Toronto', now())
  on conflict (id) do nothing;
insert into public.schedules (id, circle_id, item_id, version, pattern, locked_pattern, times, time_zone, effective_from)
  values ('0190a000-0000-7000-8000-000000000011', '0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000010', 1, 'daily_times', false, '{08:00}', 'America/Toronto', now())
  on conflict (id) do nothing;
insert into public.dose_events (id, circle_id, slot_key, item_id, patient_id, type, occurred_at, recorded_at, device_id, evidence_level, created_by)
  values ('0190a000-0000-7000-8000-000000000020', '0190a000-0000-7000-8000-000000000001', 'k', '0190a000-0000-7000-8000-000000000010', '0190a000-0000-7000-8000-000000000002', 'taken', now(), now(), 'phone-1', 'self_reported', '0190a000-0000-7000-8000-000000000002')
  on conflict (id) do nothing;
insert into public.dose_events (id, circle_id, slot_key, item_id, patient_id, type, occurred_at, recorded_at, device_id, evidence_level, created_by)
  values ('0190a000-0000-7000-8000-000000000020', '0190a000-0000-7000-8000-000000000001', 'k', '0190a000-0000-7000-8000-000000000010', '0190a000-0000-7000-8000-000000000002', 'taken', now(), now(), 'phone-1', 'self_reported', '0190a000-0000-7000-8000-000000000002')
  on conflict (id) do nothing;
select pg_temp.ok((select count(*) from public.dose_events where circle_id = '0190a000-0000-7000-8000-000000000001') = 1, 'event upload is idempotent');
insert into public.device_health (device_id, circle_id, person_id, notifications_enabled, exact_alarms_enabled, battery_optimized)
  values ('phone-1', '0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000002', true, true, false)
  on conflict (device_id) do update set battery_optimized = excluded.battery_optimized, reported_at = now();
insert into public.device_health (device_id, circle_id, person_id, notifications_enabled, exact_alarms_enabled, battery_optimized)
  values ('phone-1', '0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000002', true, true, true)
  on conflict (device_id) do update set battery_optimized = excluded.battery_optimized, reported_at = now();
select pg_temp.ok((select battery_optimized from public.device_health where device_id = 'phone-1'), 'device health upsert');

-- Another phone cannot take over the circle or read it.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000d2');
select pg_temp.fails($$select public.claim_my_circle('0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000002', 'X', 'en', 'UTC')$$, 'cannot claim someone else''s person');
select pg_temp.fails($$select public.claim_my_circle('0190a000-0000-7000-8000-000000000001', '0190a000-0000-7000-8000-000000000099', 'X', 'en', 'UTC')$$, 'cannot claim someone else''s circle');
select pg_temp.ok((select count(*) from public.items) = 0, 'outsider sees no items');
select pg_temp.ok((select count(*) from public.dose_events) = 0, 'outsider sees no events');
select pg_temp.fails($$insert into public.dose_events (id, circle_id, slot_key, item_id, patient_id, type, occurred_at, recorded_at, device_id, evidence_level, created_by)
  values ('0190a000-0000-7000-8000-000000000021', '0190a000-0000-7000-8000-000000000001', 'k', '0190a000-0000-7000-8000-000000000010', '0190a000-0000-7000-8000-000000000002', 'taken', now(), now(), 'x', 'self_reported', '0190a000-0000-7000-8000-000000000002')$$, 'outsider cannot upload events');

-- Patient-initiated family invite: the claimed patient creates a code, a
-- family member redeems it, the patient sees them and can remove them.
create temp table t (k text primary key, v text) on commit drop;
grant all on t to authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000d1');
insert into t values ('code', public.create_invite('0190a000-0000-7000-8000-000000000001', 'caregiver'));
select pg_temp.as_user('00000000-0000-0000-0000-0000000000d2');
select pg_temp.ok(public.redeem_invite((select v from t where k = 'code'), 'Sam', 'en', 'America/Toronto') ? 'circle_id', 'family member joins with the code');
select pg_temp.ok((select count(*) from public.dose_events) = 1, 'family member now sees doses');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000d1');
insert into t select 'sam', id::text from public.persons where display_name = 'Sam' and role = 'caregiver';
select pg_temp.ok((select count(*) from t where k = 'sam') = 1, 'patient sees the family member');
select public.remove_caregiver((select v::uuid from t where k = 'sam'));
select pg_temp.as_user('00000000-0000-0000-0000-0000000000d2');
select pg_temp.ok((select count(*) from public.dose_events) = 0, 'removed family member sees nothing');

-- Anonymous (not signed in) callers cannot claim.
select set_config('role', 'anon', true);
select pg_temp.fails($$select public.claim_my_circle(gen_random_uuid(), gen_random_uuid(), 'X', 'en', 'UTC')$$, 'anon cannot claim');

reset role;
do $$ begin raise exception 'ALL SYNC TESTS PASSED (rolled back)'; end $$;
