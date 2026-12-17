-- A patient's phone works offline first and creates its circle and person
-- ids locally (UUIDv7). On first sync it claims them on the server, so every
-- row it uploads keeps the same ids. Idempotent: claiming again is a no-op.
create function public.claim_my_circle(
  circle uuid, person uuid, display_name text, language text, time_zone text
) returns void language plpgsql security definer set search_path = '' as $$
declare owner uuid;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select p.auth_user_id into owner from public.persons p
    where p.id = person and p.circle_id = circle and p.role = 'patient';
  if found then
    if owner is distinct from auth.uid() then
      raise exception 'circle belongs to someone else';
    end if;
    return;
  end if;
  if exists (select 1 from public.circles c where c.id = circle)
     or exists (select 1 from public.persons p where p.id = person) then
    raise exception 'circle belongs to someone else';
  end if;
  insert into public.circles(id) values (circle);
  insert into public.persons(id, circle_id, role, display_name, language, time_zone, auth_user_id)
    values (person, circle, 'patient', display_name, language, time_zone, auth.uid());
end;
$$;
revoke all on function public.claim_my_circle(uuid, uuid, text, text, text) from public, anon;
