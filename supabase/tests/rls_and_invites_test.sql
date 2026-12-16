-- Backend security tests (spec 4, 15.2, Appendix C "Security").
-- Runs as one transaction and rolls back: nothing persists.
-- Every check raises "FAILED: ..." on failure; success raises "ALL BACKEND TESTS PASSED (rolled back)".
begin;

-- Fictional test users.
insert into auth.users (id, aud, role, email, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000a1', 'authenticated', 'authenticated', 'carer-a@example.test', false),
  ('00000000-0000-0000-0000-0000000000a2', 'authenticated', 'authenticated', 'carer-b@example.test', false),
  ('00000000-0000-0000-0000-0000000000b1', 'authenticated', 'authenticated', null, true),
  ('00000000-0000-0000-0000-0000000000c1', 'authenticated', 'authenticated', 'outsider@example.test', false);

create temp table t (k text primary key, v text) on commit drop;
grant all on t to authenticated;

create or replace function pg_temp.as_user(u uuid) returns void language plpgsql as $$
begin
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
end $$;
create or replace function pg_temp.as_admin() returns void language plpgsql as $$
begin
  perform set_config('role', 'postgres', true);
end $$;
create or replace function pg_temp.ok(cond boolean, name text) returns void language plpgsql as $$
begin
  if not coalesce(cond, false) then raise exception 'FAILED: %', name; end if;
end $$;

-- Caregiver A sets up "Mom" and gets a patient code.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
insert into t values ('circle', public.create_patient_circle('Mom', 'ar', 'America/Toronto', 'Sam', 'en', 'America/Toronto')::text);
insert into t values ('patient_code', public.create_invite((select v::uuid from t where k='circle'), 'patient'));
select pg_temp.ok(length((select v from t where k='patient_code')) = 8, 'code has 8 characters');
select pg_temp.ok((select v from t where k='patient_code') !~ '[01OIL]', 'code avoids ambiguous characters');

-- Only the hash is stored.
select pg_temp.as_admin();
select pg_temp.ok(not exists (select 1 from public.invites where encode(code_hash, 'escape') like '%' || (select v from t where k='patient_code') || '%'), 'plain code not stored');

-- Mom's phone (anonymous) redeems the patient code.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
select pg_temp.ok((public.redeem_invite((select v from t where k='patient_code'), 'Mom', 'ar', 'America/Toronto')->>'circle_id')::uuid = (select v::uuid from t where k='circle'), 'patient redeems code');
select pg_temp.ok(public.my_role((select v::uuid from t where k='circle')) = 'patient', 'redeemer is the patient');
select pg_temp.ok(public.redeem_invite((select v from t where k='patient_code'), 'Mom', 'ar', 'America/Toronto')->>'error' = 'code_already_used', 'code is single-use');

-- Mom invites caregiver B (patient-initiated path).
insert into t values ('carer_code', public.create_invite((select v::uuid from t where k='circle'), 'caregiver'));
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a2');
select pg_temp.ok(public.redeem_invite(lower((select v from t where k='carer_code')), 'Ali', 'fr', 'America/Toronto') ? 'circle_id', 'caregiver redeems code, case-insensitive');

-- Data written by members.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
insert into public.items (id, circle_id, patient_id, kind, display_name, verification_method, created_zone)
  values ('11111111-1111-1111-1111-111111111111', (select v::uuid from t where k='circle'),
          (select id from public.persons where circle_id = (select v::uuid from t where k='circle') and role = 'patient'),
          'prescription', 'Fictionol', 'label_exact', 'America/Toronto');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
insert into public.dose_events (id, circle_id, slot_key, item_id, patient_id, type, occurred_at, recorded_at, device_id, evidence_level, created_by)
  values ('22222222-2222-2222-2222-222222222222', (select v::uuid from t where k='circle'), 'k', '11111111-1111-1111-1111-111111111111',
          public.my_person_id((select v::uuid from t where k='circle')), 'taken', now(), now(), 'mom-phone', 'self_reported',
          public.my_person_id((select v::uuid from t where k='circle')));
select pg_temp.ok((select count(*) from public.dose_events) = 1, 'patient reads own events');

-- A second take from another device is accepted and kept (decision 4).
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a2');
insert into public.dose_events (id, circle_id, slot_key, item_id, patient_id, type, occurred_at, recorded_at, device_id, evidence_level, created_by)
  values ('33333333-3333-3333-3333-333333333333', (select v::uuid from t where k='circle'), 'k', '11111111-1111-1111-1111-111111111111',
          (select id from public.persons where circle_id = (select v::uuid from t where k='circle') and role = 'patient'),
          'caregiver_recorded', now(), now(), 'ali-phone', 'caregiver_recorded', public.my_person_id((select v::uuid from t where k='circle')));
select pg_temp.ok((select count(*) from public.dose_events where slot_key = 'k') = 2, 'both devices'' takes are kept');

-- Cross-circle denial: an outsider sees nothing and cannot write.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
select pg_temp.ok((select count(*) from public.items) = 0, 'outsider cannot read items');
select pg_temp.ok((select count(*) from public.dose_events) = 0, 'outsider cannot read events');
select pg_temp.ok((select count(*) from public.persons) = 0, 'outsider cannot read persons');
select pg_temp.ok((select count(*) from public.circles) = 0, 'outsider cannot read circles');
do $$ begin
  insert into public.items (id, circle_id, patient_id, kind, display_name, verification_method, created_zone)
    values (gen_random_uuid(), (select v::uuid from t where k='circle'),
            '00000000-0000-0000-0000-000000000000', 'vitamin', 'X', 'none', 'UTC');
  raise exception 'FAILED: outsider inserted an item';
exception when insufficient_privilege or foreign_key_violation then null;
end $$;
do $$ begin
  perform public.create_invite((select v::uuid from t where k='circle'), 'caregiver');
  raise exception 'FAILED: outsider created an invite';
exception when raise_exception then
  if sqlerrm like 'FAILED%' then raise; end if;
end $$;
select pg_temp.ok((select count(*) from public.invites) = 0, 'invites table is not readable directly');
update public.items set display_name = 'Hacked';
select pg_temp.as_admin();
select pg_temp.ok((select display_name from public.items) = 'Fictionol', 'outsider cannot update items');

-- A patient cannot write a caregiver record or impersonate someone.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
do $$ begin
  insert into public.dose_events (id, circle_id, slot_key, item_id, patient_id, type, occurred_at, recorded_at, device_id, evidence_level, created_by)
    values (gen_random_uuid(), (select v::uuid from t where k='circle'), 'k2', '11111111-1111-1111-1111-111111111111',
            public.my_person_id((select v::uuid from t where k='circle')), 'caregiver_recorded', now(), now(), 'x', 'caregiver_recorded',
            public.my_person_id((select v::uuid from t where k='circle')));
  raise exception 'FAILED: patient wrote a caregiver record';
exception when insufficient_privilege then null;
end $$;

-- Append-only journal: no update or delete, even for members.
do $$ begin
  update public.dose_events set note = 'x';
exception when raise_exception then
  if sqlerrm <> 'dose journal is append-only' then raise; end if;
end $$;
delete from public.dose_events;
select pg_temp.as_admin();
select pg_temp.ok((select count(*) from public.dose_events) = 2, 'events cannot be deleted by members');
do $$ begin
  delete from public.dose_events;
  raise exception 'FAILED: journal delete allowed';
exception when raise_exception then
  if sqlerrm like 'FAILED%' then raise; end if;
end $$;

-- Revocation is immediate: Mom removes caregiver B.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
select public.remove_caregiver((select id from public.persons where display_name = 'Ali'));
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a2');
select pg_temp.ok((select count(*) from public.dose_events) = 0, 'removed caregiver loses access at once');

-- Expired code.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
insert into t values ('old_code', public.create_invite((select v::uuid from t where k='circle'), 'caregiver'));
select pg_temp.as_admin();
update public.invites set expires_at = now() - interval '1 second' where used_at is null;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
select pg_temp.ok(public.redeem_invite((select v from t where k='old_code'), 'Z', 'en', 'UTC')->>'error' = 'code_expired', 'expired code is refused');

-- Rate limit: after 5 failures, even a valid code is refused.
select public.redeem_invite('WRONG' || g, 'Z', 'en', 'UTC') from generate_series(1, 4) g;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
insert into t values ('fresh', public.create_invite((select v::uuid from t where k='circle'), 'caregiver'));
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
select pg_temp.ok(public.redeem_invite((select v from t where k='fresh'), 'Z', 'en', 'UTC')->>'error' = 'too_many_attempts', 'throttled after 5 failures');

-- End by raising, so the whole run rolls back even if the client wraps it in its own transaction.
do $$ begin raise exception 'ALL BACKEND TESTS PASSED (rolled back)'; end $$;
rollback;
