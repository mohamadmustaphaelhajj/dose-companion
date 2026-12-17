-- Bottle check on/off per medication (spec 8: changeable by patient or
-- caregiver). The later change wins between phones, by this time.
alter table public.items add column verification_updated_at timestamptz;

-- 'none' now means the check is off. Before, prescriptions stored 'none'
-- and were checked by their strength anyway.
update public.items
   set verification_method = 'label_exact'
 where kind = 'prescription'
   and verification_method = 'none'
   and strength_text is not null;
