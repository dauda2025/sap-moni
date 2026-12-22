-- Sap Moni: resume an account by phone number instead of failing with
-- 23505 duplicate key on profiles_phone_key.
--
-- Each anonymous session is a NEW auth user, but phone numbers identify
-- people. claim_profile() re-attaches the existing profile row for that phone
-- to the calling session (or creates it on first use). SECURITY DEFINER so a
-- fresh session can find its own row despite RLS.
--
-- NOTE: without OTP this trusts whoever types the number (MVP only).
-- Production must verify the phone (SMS OTP) before attaching a session.

create or replace function public.claim_profile(profile jsonb)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  existing public.profiles;
  result public.profiles;
begin
  if auth.uid() is null then
    raise exception 'not authenticated';
  end if;

  select * into existing from public.profiles where phone = profile ->> 'phone' limit 1;

  if existing.id is not null then
    update public.profiles set
      auth_id = auth.uid(),
      name = coalesce(profile ->> 'name', name),
      role = coalesce(profile ->> 'role', role),
      city = coalesce(profile ->> 'city', city),
      whatsapp_number = coalesce(profile ->> 'whatsapp_number', whatsapp_number),
      audience_views = coalesce((profile ->> 'audience_views')::int, audience_views),
      contacts = coalesce((profile ->> 'contacts')::int, contacts),
      business_name = coalesce(profile ->> 'business_name', business_name),
      payment_provider = coalesce(profile ->> 'payment_provider', payment_provider),
      payment_number = coalesce(profile ->> 'payment_number', payment_number),
      balance_leones = coalesce((profile ->> 'balance_leones')::numeric, balance_leones)
    where id = existing.id
    returning * into result;
  else
    insert into public.profiles (
      auth_id, name, phone, role, city, whatsapp_number, audience_views, contacts,
      business_name, payment_provider, payment_number, referral_code, balance_leones
    ) values (
      auth.uid(),
      profile ->> 'name',
      profile ->> 'phone',
      profile ->> 'role',
      coalesce(profile ->> 'city', 'Freetown'),
      profile ->> 'whatsapp_number',
      coalesce((profile ->> 'audience_views')::int, 0),
      coalesce((profile ->> 'contacts')::int, 0),
      profile ->> 'business_name',
      coalesce(profile ->> 'payment_provider', 'orangeMoney'),
      profile ->> 'payment_number',
      profile ->> 'referral_code',
      coalesce((profile ->> 'balance_leones')::numeric, 0)
    )
    returning * into result;
  end if;

  return result;
end;
$$;

revoke all on function public.claim_profile(jsonb) from public;
grant execute on function public.claim_profile(jsonb) to authenticated;
