-- Dose Companion backend schema (spec 5.1, 4, 15.2). Every row carries
-- circle_id; row-level security limits each user to circles they belong to.

create extension if not exists pgcrypto with schema extensions;

-- Circles and people -------------------------------------------------------

create table public.circles (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);

-- A person is one membership in one circle. A caregiver helping two parents
-- has two rows (one circle per parent), both with the same auth_user_id.
create table public.persons (
  id uuid primary key default gen_random_uuid(),
  circle_id uuid not null references public.circles(id) on delete cascade,
  role text not null check (role in ('patient', 'caregiver')),
  display_name text not null check (length(trim(display_name)) between 1 and 80),
  language text not null default 'en' check (language in ('en', 'fr', 'ar')),
  time_zone text not null,
  auth_user_id uuid references auth.users(id) on delete set null,
  breakfast_time time, lunch_time time, dinner_time time, bedtime time,
  removed_at timestamptz,
  created_at timestamptz not null default now()
);
create index persons_by_user on public.persons(auth_user_id) where removed_at is null;
create unique index one_active_membership_per_user
  on public.persons(circle_id, auth_user_id) where auth_user_id is not null and removed_at is null;
-- Exactly one patient per circle (one circle per parent).
create unique index one_patient_per_circle on public.persons(circle_id) where role = 'patient';

-- Membership helpers. SECURITY DEFINER so policies can read persons without
-- recursing into persons' own policies.
create function public.is_member(c uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.persons p
    where p.circle_id = c and p.auth_user_id = auth.uid() and p.removed_at is null
  );
$$;

create function public.my_person_id(c uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select p.id from public.persons p
  where p.circle_id = c and p.auth_user_id = auth.uid() and p.removed_at is null
  limit 1;
$$;

create function public.my_role(c uuid) returns text
language sql stable security definer set search_path = '' as $$
  select p.role from public.persons p
  where p.circle_id = c and p.auth_user_id = auth.uid() and p.removed_at is null
  limit 1;
$$;

-- Items and schedules --------------------------------------------------------

create table public.items (
  id uuid primary key,
  circle_id uuid not null references public.circles(id) on delete cascade,
  patient_id uuid not null references public.persons(id),
  kind text not null check (kind in ('prescription', 'vitamin', 'supplement', 'other')),
  display_name text not null check (length(trim(display_name)) between 1 and 120),
  strength_text text check (length(strength_text) <= 80),
  strength_value numeric check (strength_value > 0),
  strength_unit text check (strength_unit in ('mg', 'mcg', 'g', 'iu', 'ml', '%', 'other')),
  form text check (form in ('tablet', 'capsule', 'liquid', 'other')),
  quantity_per_dose_text text check (length(quantity_per_dose_text) <= 80),
  directions_text text check (length(directions_text) <= 2000),
  din text check (din ~ '^[0-9]{8}$'),
  aliases text[] not null default '{}',
  verification_method text not null check (verification_method in
    ('label_exact', 'tapped_words', 'appearance', 'barcode', 'custom_label', 'none')),
  verification_params jsonb not null default '{}',
  source text not null default 'bottle' check (source in ('bottle', 'blister_pack', 'other')),
  priority text not null default 'normal' check (priority in ('normal', 'important', 'high')),
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  created_zone text not null
);
create index items_by_circle on public.items(circle_id);

create table public.schedules (
  id uuid primary key,
  circle_id uuid not null references public.circles(id) on delete cascade,
  item_id uuid not null references public.items(id),
  version int not null check (version >= 1),
  pattern text not null check (pattern in
    ('daily_times', 'every_n_hours', 'weekly', 'every_n_days', 'as_needed')),
  locked_pattern boolean not null,
  times time[] not null default '{}',
  interval_hours int check (interval_hours between 1 and 24),
  days_of_week int[] not null default '{}',
  every_n_days int check (every_n_days >= 2),
  anchor_date date,
  as_needed_min_interval_hours numeric,
  as_needed_max_per_day int,
  time_zone text not null,
  effective_from timestamptz not null,
  unique (item_id, version)
);

-- Dose journal (append-only) ---------------------------------------------------

-- No unique "one taken per slot" here: two devices recording the same slot
-- offline are both kept and flagged (decision 4). Each phone enforces it
-- locally.
create table public.dose_events (
  id uuid primary key, -- client UUIDv7: idempotent upserts
  circle_id uuid not null references public.circles(id) on delete cascade,
  slot_key text not null,
  item_id uuid not null references public.items(id),
  patient_id uuid not null references public.persons(id),
  type text not null check (type in
    ('taken', 'unsure', 'undone', 'skipped_intentionally', 'caregiver_recorded')),
  occurred_at timestamptz not null,
  recorded_at timestamptz not null,
  received_at timestamptz not null default now(),
  device_id text not null,
  evidence_level text check (evidence_level in
    ('observed', 'manually_matched', 'self_reported', 'caregiver_recorded')),
  verification jsonb not null default '{}',
  note text check (length(note) <= 500),
  created_by uuid not null references public.persons(id),
  undoes_event_id uuid references public.dose_events(id),
  confirmed_early boolean not null default false,
  check ((type in ('taken', 'caregiver_recorded')) = (evidence_level is not null)),
  check ((type = 'undone') = (undoes_event_id is not null))
);
create index dose_events_by_slot on public.dose_events(circle_id, slot_key);
create index dose_events_by_patient_time on public.dose_events(patient_id, occurred_at);

create function public.reject_change() returns trigger language plpgsql set search_path = '' as $$
begin
  raise exception 'dose journal is append-only';
end;
$$;
create trigger dose_events_append_only before update or delete on public.dose_events
  for each row execute function public.reject_change();

-- Alerts, consent, device health ----------------------------------------------

create table public.alerts (
  id uuid primary key default gen_random_uuid(),
  circle_id uuid not null references public.circles(id) on delete cascade,
  patient_id uuid not null references public.persons(id),
  item_id uuid references public.items(id),
  slot_key text,
  kind text not null check (kind in
    ('late', 'no_confirmation', 'override_double_dose', 'detector_disagrees', 'device_health')),
  created_at timestamptz not null default now(),
  acknowledged_by uuid references public.persons(id),
  acknowledged_at timestamptz
);
-- Idempotent alert creation: one alert of a kind per slot.
create unique index one_alert_per_slot_kind on public.alerts(circle_id, slot_key, kind)
  where slot_key is not null;

create table public.consent_records (
  id uuid primary key default gen_random_uuid(),
  circle_id uuid not null references public.circles(id) on delete cascade,
  person_id uuid not null references public.persons(id),
  kind text not null check (kind in ('cloud_label_upload')),
  granted_at timestamptz not null default now(),
  scope jsonb not null default '{}'
);

create table public.device_health (
  device_id text primary key,
  circle_id uuid not null references public.circles(id) on delete cascade,
  person_id uuid not null references public.persons(id),
  notifications_enabled boolean,
  exact_alarms_enabled boolean,
  battery_optimized boolean,
  reminders_scheduled_through timestamptz,
  last_alarm_fired_at timestamptz,
  app_version text,
  reported_at timestamptz not null default now()
);

-- Invites (spec 4.2) ---------------------------------------------------------

create table public.invites (
  id uuid primary key default gen_random_uuid(),
  circle_id uuid not null references public.circles(id) on delete cascade,
  code_hash bytea not null unique, -- only a hash is stored
  target_role text not null check (target_role in ('patient', 'caregiver')),
  created_by uuid not null references public.persons(id),
  expires_at timestamptz not null,
  used_at timestamptz,
  used_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table public.invite_failures (
  auth_user_id uuid not null,
  failed_at timestamptz not null default now()
);
create index invite_failures_recent on public.invite_failures(auth_user_id, failed_at);

-- Row-level security -----------------------------------------------------------

alter table public.circles enable row level security;
alter table public.persons enable row level security;
alter table public.items enable row level security;
alter table public.schedules enable row level security;
alter table public.dose_events enable row level security;
alter table public.alerts enable row level security;
alter table public.consent_records enable row level security;
alter table public.device_health enable row level security;
alter table public.invites enable row level security;
alter table public.invite_failures enable row level security;
-- invites and invite_failures have no policies: reachable only through the
-- security-definer functions below.

create policy circles_read on public.circles for select to authenticated
  using (public.is_member(id));

create policy persons_read on public.persons for select to authenticated
  using (public.is_member(circle_id));
create policy persons_update_self on public.persons for update to authenticated
  using (auth_user_id = auth.uid() and removed_at is null)
  with check (auth_user_id = auth.uid() and removed_at is null);

create policy items_read on public.items for select to authenticated
  using (public.is_member(circle_id));
create policy items_insert on public.items for insert to authenticated
  with check (public.is_member(circle_id)
    and exists (select 1 from public.persons p where p.id = patient_id
                and p.circle_id = items.circle_id and p.role = 'patient'));
create policy items_update on public.items for update to authenticated
  using (public.is_member(circle_id)) with check (public.is_member(circle_id));

create policy schedules_read on public.schedules for select to authenticated
  using (public.is_member(circle_id));
create policy schedules_insert on public.schedules for insert to authenticated
  with check (public.is_member(circle_id)
    and exists (select 1 from public.items i where i.id = item_id and i.circle_id = schedules.circle_id));

create policy dose_events_read on public.dose_events for select to authenticated
  using (public.is_member(circle_id));
create policy dose_events_insert on public.dose_events for insert to authenticated
  with check (
    public.is_member(circle_id)
    and created_by = public.my_person_id(circle_id)
    -- Only caregivers write caregiver records; patients write their own.
    and (type <> 'caregiver_recorded' or public.my_role(circle_id) = 'caregiver')
    and exists (select 1 from public.items i where i.id = item_id
                and i.circle_id = dose_events.circle_id and i.patient_id = dose_events.patient_id)
  );

create policy alerts_read on public.alerts for select to authenticated
  using (public.is_member(circle_id));
create policy alerts_ack on public.alerts for update to authenticated
  using (public.is_member(circle_id)) with check (public.is_member(circle_id));

create policy consent_read on public.consent_records for select to authenticated
  using (public.is_member(circle_id));
create policy consent_insert on public.consent_records for insert to authenticated
  with check (person_id = public.my_person_id(circle_id));

create policy health_read on public.device_health for select to authenticated
  using (public.is_member(circle_id));
create policy health_write on public.device_health for insert to authenticated
  with check (person_id = public.my_person_id(circle_id));
create policy health_update on public.device_health for update to authenticated
  using (person_id = public.my_person_id(circle_id))
  with check (person_id = public.my_person_id(circle_id));

-- No delete policies anywhere: deleting circle data goes through a reviewed
-- function in Phase 6 (spec 4.3).

-- Functions: circles, invites, revocation --------------------------------------

-- Unambiguous alphabet: no 0/O, 1/I/L.
create function public._new_invite_code() returns text
language plpgsql volatile set search_path = '' as $$
declare
  alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  bytes bytea := extensions.gen_random_bytes(8);
  code text := '';
begin
  for i in 0..7 loop
    code := code || substr(alphabet, 1 + (get_byte(bytes, i) % length(alphabet)), 1);
  end loop;
  return code;
end;
$$;

create function public._hash_code(code text) returns bytea
language sql immutable set search_path = '' as $$
  select extensions.digest(upper(regexp_replace(code, '[^A-Za-z0-9]', '', 'g')), 'sha256');
$$;

-- A patient's own first launch (patient-initiated path).
create function public.create_my_circle(display_name text, language text, time_zone text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare c uuid;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into public.circles default values returning id into c;
  insert into public.persons(circle_id, role, display_name, language, time_zone, auth_user_id)
    values (c, 'patient', display_name, language, time_zone, auth.uid());
  return c;
end;
$$;

-- A caregiver sets up a parent ("Mom") before the parent's phone is linked.
create function public.create_patient_circle(
  patient_name text, patient_language text, patient_time_zone text,
  my_name text, my_language text, my_time_zone text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare c uuid;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into public.circles default values returning id into c;
  insert into public.persons(circle_id, role, display_name, language, time_zone)
    values (c, 'patient', patient_name, patient_language, patient_time_zone);
  insert into public.persons(circle_id, role, display_name, language, time_zone, auth_user_id)
    values (c, 'caregiver', my_name, my_language, my_time_zone, auth.uid());
  return c;
end;
$$;

-- Returns the plain code once; only its hash is stored. Single use, 24 hours.
create function public.create_invite(circle uuid, target_role text)
returns text language plpgsql security definer set search_path = '' as $$
declare code text; me uuid := public.my_person_id(circle);
begin
  if me is null then raise exception 'not a member of this circle'; end if;
  if target_role not in ('patient', 'caregiver') then raise exception 'invalid role'; end if;
  -- A patient code also serves reinstalls: redeeming it relinks the new device.
  code := public._new_invite_code();
  insert into public.invites(circle_id, code_hash, target_role, created_by, expires_at)
    values (circle, public._hash_code(code), target_role, me, now() + interval '24 hours');
  return code;
end;
$$;

-- Redeems a code for the signed-in user. Returns {"circle_id": ...} or
-- {"error": "invalid_code" | "code_already_used" | "code_expired" |
-- "too_many_attempts" | "already_a_member"}. Errors are returned, not raised,
-- so failed attempts are recorded. Throttle: 5 failures per user per 15
-- minutes. Per-IP throttling belongs at the edge (Phase 1).
create function public.redeem_invite(code text, display_name text, language text, time_zone text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare inv public.invites;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if (select count(*) from public.invite_failures f
      where f.auth_user_id = auth.uid() and f.failed_at > now() - interval '15 minutes') >= 5 then
    return jsonb_build_object('error', 'too_many_attempts');
  end if;
  select * into inv from public.invites i where i.code_hash = public._hash_code(code) for update;
  if inv.id is null or inv.used_at is not null or inv.expires_at <= now() then
    insert into public.invite_failures(auth_user_id) values (auth.uid());
    return jsonb_build_object('error', case
      when inv.id is null then 'invalid_code'
      when inv.used_at is not null then 'code_already_used'
      else 'code_expired' end);
  end if;
  if inv.target_role = 'patient' then
    -- Link this device's account to the circle's patient profile (also the
    -- reinstall path: the previous device's link is replaced, history stays).
    update public.persons p set auth_user_id = auth.uid(),
      language = redeem_invite.language, time_zone = redeem_invite.time_zone
      where p.circle_id = inv.circle_id and p.role = 'patient';
  else
    if public.is_member(inv.circle_id) then
      return jsonb_build_object('error', 'already_a_member');
    end if;
    insert into public.persons(circle_id, role, display_name, language, time_zone, auth_user_id)
      values (inv.circle_id, 'caregiver', display_name, language, time_zone, auth.uid());
  end if;
  update public.invites set used_at = now(), used_by = auth.uid() where id = inv.id;
  return jsonb_build_object('circle_id', inv.circle_id);
end;
$$;

-- Patients may remove any caregiver; caregivers may remove other caregivers.
-- Access ends immediately because every policy checks removed_at.
create function public.remove_caregiver(person uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare target public.persons;
begin
  select * into target from public.persons p where p.id = person;
  if target.id is null or target.role <> 'caregiver' then raise exception 'not a caregiver'; end if;
  if public.my_person_id(target.circle_id) is null then raise exception 'not a member of this circle'; end if;
  update public.persons set removed_at = now() where id = target.id and removed_at is null;
end;
$$;

revoke all on function public._new_invite_code() from public, anon, authenticated;
revoke all on function public._hash_code(text) from public, anon, authenticated;
revoke all on function public.is_member(uuid) from public, anon;
revoke all on function public.my_person_id(uuid) from public, anon;
revoke all on function public.my_role(uuid) from public, anon;
revoke all on function public.create_my_circle(text, text, text) from public, anon;
revoke all on function public.create_patient_circle(text, text, text, text, text, text) from public, anon;
revoke all on function public.create_invite(uuid, text) from public, anon;
revoke all on function public.redeem_invite(text, text, text, text) from public, anon;
revoke all on function public.remove_caregiver(uuid) from public, anon;
grant execute on function public.is_member(uuid) to authenticated;
grant execute on function public.my_person_id(uuid) to authenticated;
grant execute on function public.my_role(uuid) to authenticated;
grant execute on function public.create_my_circle(text, text, text) to authenticated;
grant execute on function public.create_patient_circle(text, text, text, text, text, text) to authenticated;
grant execute on function public.create_invite(uuid, text) to authenticated;
grant execute on function public.redeem_invite(text, text, text, text) to authenticated;
grant execute on function public.remove_caregiver(uuid) to authenticated;
