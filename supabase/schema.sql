-- Sap Moni (Sierra Leone) — Supabase schema v2
-- Mirrors lib/domain/entities.dart. Run in the Supabase SQL Editor
-- (Dashboard -> SQL Editor -> New query -> paste -> Run). Safe to re-run:
-- tables are dropped and recreated.
--
-- Auth model (MVP): the app signs in anonymously (Dashboard ->
-- Authentication -> Providers -> Anonymous MUST be enabled), then upserts a
-- profiles row whose auth_id is the anonymous user's id. Phone numbers are
-- stored on the profile. Swap to phone-OTP auth later for production.
-- Earnings/payout ledger writes are meant to move server-side (Edge
-- Functions) — client inserts into wallet_transactions are allowed for the
-- MVP only under the "own wallet" insert policy below; tighten before launch.

drop table if exists public.task_completions cascade;
drop table if exists public.referrals cascade;
drop table if exists public.notifications cascade;
drop table if exists public.wallet_transactions cascade;
drop table if exists public.missions cascade;
drop table if exists public.campaigns cascade;
drop table if exists public.paid_tasks cascade;
drop table if exists public.profiles cascade;
drop function if exists public.caller_profile_id() cascade;
drop function if exists public.profile_owned_or_demo(uuid) cascade;

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------- profiles
create table public.profiles (
  id uuid primary key default gen_random_uuid(),
  auth_id uuid unique references auth.users (id) on delete set null,
  name text not null,
  phone text not null unique,               -- +232...
  role text not null check (role in ('publisher', 'advertiser')),
  city text not null default 'Freetown',
  whatsapp_number text,
  audience_views int not null default 0,    -- publisher: typical status views
  contacts int not null default 0,
  business_name text,                       -- advertiser
  payment_provider text not null default 'orangeMoney'
    check (payment_provider in ('orangeMoney', 'afriMoney')),
  payment_number text,
  referral_code text not null unique,
  referred_by uuid references public.profiles (id) on delete set null,
  balance_leones numeric(14, 2) not null default 0,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------- campaigns
create table public.campaigns (
  id uuid primary key default gen_random_uuid(),
  advertiser_id uuid not null references public.profiles (id) on delete cascade,
  business_name text not null,
  title text not null,
  caption text not null,
  category text not null,
  creative_emoji text not null default '📣',
  creative_color int not null default 0,   -- ARGB
  creative_url text,                       -- storage path once creatives upload
  budget_leones numeric(14, 2) not null check (budget_leones > 0),
  spent_leones numeric(14, 2) not null default 0,
  rate_per_view numeric(10, 4) not null check (rate_per_view > 0),
  duration_hours int not null default 24,
  target_publishers int not null default 0,
  accepted_publishers int not null default 0,
  verified_views int not null default 0,
  status text not null default 'running' check (status in ('running', 'paused', 'ended')),
  tracked_link text not null default '',   -- optional advertiser landing link
  link_clicks int not null default 0,      -- clicks counted in-app
  created_at timestamptz not null default now()
);

-- ----------------------------------------------------------------- missions
create table public.missions (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references public.campaigns (id) on delete cascade,
  publisher_id uuid references public.profiles (id) on delete set null, -- null = available
  title text not null,
  business_name text not null,
  caption text not null,
  category text not null,
  creative_emoji text not null default '📣',
  creative_color int not null default 0,
  creative_url text,
  rate_per_view numeric(10, 4) not null,
  duration_hours int not null default 24,
  status text not null default 'available' check (status in
    ('available', 'accepted', 'posted', 'proofSubmitted', 'approved', 'rejected', 'expired')),
  posted_at timestamptz,
  mission_code text,                       -- unique code the publisher must post
  proof_views int,
  proof_submitted_at timestamptz,
  proof_image_url text,                    -- storage path of the screenshot
  proof_flags jsonb not null default '[]'::jsonb,  -- anti-fraud findings
  risk_score int not null default 0,        -- >= 40 forces manual review
  earned_leones numeric(14, 2),
  rejection_reason text,
  created_at timestamptz not null default now()
);
create index missions_publisher_idx on public.missions (publisher_id);
create index missions_status_idx on public.missions (status);
create index missions_campaign_idx on public.missions (campaign_id);

-- -------------------------------------------------------- wallet transactions
create table public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  type text not null check (type in
    ('missionEarning', 'referralEarning', 'taskReward', 'welcomeBonus', 'withdrawal', 'campaignFunding')),
  title text not null,
  subtitle text,
  amount_leones numeric(14, 2) not null,   -- signed: + credit, - debit
  is_pending boolean not null default false,
  provider_ref text,                       -- mobile-money payout reference
  created_at timestamptz not null default now()
);
create index wallet_user_idx on public.wallet_transactions (user_id, created_at desc);

-- ------------------------------------------------------------- notifications
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  body text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);

-- ---------------------------------------------------------------- referrals
create table public.referrals (
  id uuid primary key default gen_random_uuid(),
  referrer_id uuid not null references public.profiles (id) on delete cascade,
  referred_id uuid references public.profiles (id) on delete set null,
  invitee_name text,
  invitee_phone text,
  status text not null default 'invited' check (status in ('invited', 'joined', 'active')),
  earned_leones numeric(14, 2) not null default 0,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------- paid tasks
create table public.paid_tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  reward_leones numeric(10, 2) not null,
  is_active boolean not null default true
);
create table public.task_completions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  task_id uuid not null references public.paid_tasks (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, task_id)
);

-- Perceptual hashes of submitted proof screenshots (duplicate detection)
create table public.proof_hashes (
  hash text primary key,
  publisher_id uuid references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);

insert into public.paid_tasks (title, description, reward_leones) values
  ('Share your signup link', 'Post your Sap Moni referral link to your WhatsApp Status for 4 hours.', 1.50),
  ('Invite 3 friends', 'Invite 3 friends who join as publishers and earn your first referral commission.', 3.00),
  ('Complete your audience profile', 'Add your typical status views and contacts so advertisers can match you faster.', 0.50);

-- ------------------------------------------------------------- RLS helpers
-- The caller's own profile id (SECURITY DEFINER so policies based on it do
-- not recurse into profiles RLS).
create or replace function public.caller_profile_id()
returns uuid language sql stable security definer set search_path = public as $$
  select id from public.profiles where auth_id = auth.uid() limit 1;
$$;

-- True when profile_id belongs to the caller, or is a system/demo profile
-- (auth_id is null — seeded catalogue advertiser). MVP seeding allowance;
-- tighten before production launch.
create or replace function public.profile_owned_or_demo(profile_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles p
    where p.id = profile_id and (p.auth_id = auth.uid() or p.auth_id is null)
  );
$$;

-- ---------------------------------------------------------------------- RLS
alter table public.profiles enable row level security;
alter table public.campaigns enable row level security;
alter table public.missions enable row level security;
alter table public.wallet_transactions enable row level security;
alter table public.notifications enable row level security;
alter table public.referrals enable row level security;
alter table public.paid_tasks enable row level security;
alter table public.task_completions enable row level security;
alter table public.proof_hashes enable row level security;

-- NOTE: also readable when auth_id is null (demo/system profiles) so that
-- INSERT ... RETURNING of seeded catalogue rows passes the SELECT policy.
create policy "read own or demo profile" on public.profiles
  for select using (auth_id = auth.uid() or auth_id is null);
create policy "insert own or demo profile" on public.profiles
  for insert with check (auth_id = auth.uid() or auth_id is null);
create policy "update own profile" on public.profiles
  for update using (auth_id = auth.uid()) with check (auth_id = auth.uid());

create policy "read running or own campaigns" on public.campaigns
  for select using (status = 'running' or public.profile_owned_or_demo(advertiser_id));
create policy "insert own or demo campaigns" on public.campaigns
  for insert with check (public.profile_owned_or_demo(advertiser_id));
create policy "update own campaigns" on public.campaigns
  for update using (public.profile_owned_or_demo(advertiser_id))
  with check (public.profile_owned_or_demo(advertiser_id));

create policy "read available or own missions" on public.missions
  for select using (
    publisher_id is null
    or public.profile_owned_or_demo(publisher_id)
    or exists (select 1 from public.campaigns c
               where c.id = campaign_id and public.profile_owned_or_demo(c.advertiser_id))
  );
create policy "insert missions for own campaigns" on public.missions
  for insert with check (
    exists (select 1 from public.campaigns c
            where c.id = campaign_id and public.profile_owned_or_demo(c.advertiser_id))
  );
create policy "claim or update own missions" on public.missions
  for update using (publisher_id is null or public.profile_owned_or_demo(publisher_id))
  with check (publisher_id is null or public.profile_owned_or_demo(publisher_id));

create policy "read own wallet" on public.wallet_transactions
  for select using (user_id = public.caller_profile_id());
create policy "insert own wallet" on public.wallet_transactions
  for insert with check (user_id = public.caller_profile_id());

create policy "read own notifications" on public.notifications
  for select using (user_id = public.caller_profile_id());
create policy "insert own notifications" on public.notifications
  for insert with check (user_id = public.caller_profile_id());
create policy "update own notifications" on public.notifications
  for update using (user_id = public.caller_profile_id())
  with check (user_id = public.caller_profile_id());

create policy "read own referrals" on public.referrals
  for select using (referrer_id = public.caller_profile_id());
create policy "insert own referrals" on public.referrals
  for insert with check (referrer_id = public.caller_profile_id());

create policy "tasks readable" on public.paid_tasks
  for select using (is_active);

create policy "read own task completions" on public.task_completions
  for select using (user_id = public.caller_profile_id());
create policy "insert own task completions" on public.task_completions
  for insert with check (user_id = public.caller_profile_id());

-- MVP: hashes are comparable by any signed-in client; move to a
-- SECURITY DEFINER function / Edge Function before production launch.
create policy "read proof hashes" on public.proof_hashes
  for select using (true);
create policy "insert proof hashes" on public.proof_hashes
  for insert with check (true);

-- --------------------------------------------------------------- privileges
-- Tables created via the SQL Editor get no API grants by default; without
-- these PostgREST returns 42501 "permission denied for table ...".
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on
  public.profiles,
  public.campaigns,
  public.missions,
  public.wallet_transactions,
  public.notifications,
  public.referrals,
  public.task_completions
to authenticated;
grant select on public.paid_tasks to anon, authenticated;
grant select, insert, update, delete on public.paid_tasks to authenticated;
grant select, insert, update, delete on public.proof_hashes to authenticated;

-- Storage buckets (create via Dashboard -> Storage if the insert below is
-- not permitted): 'creatives' (public read) and 'proofs' (private;
-- publisher-write / advertiser-read via signed URLs).
insert into storage.buckets (id, name, public)
values ('creatives', 'creatives', true), ('proofs', 'proofs', false)
on conflict (id) do nothing;

-- Resume-by-phone helper (see supabase/migration_profile_claim.sql).
-- Attaches the existing profile for a phone number to the calling session.
-- Production must verify the phone with OTP before claiming.
create or replace function public.claim_profile(profile jsonb)
returns public.profiles
language plpgsql
security definer
set search_path = public
as `
declare
  existing public.profiles;
  result public.profiles;
begin
  if auth.uid() is null then raise exception 'not authenticated'; end if;
  select * into existing from public.profiles where phone = profile ->> 'phone' limit 1;
  if existing.id is not null then
    update public.profiles set auth_id = auth.uid(),
      name = coalesce(profile ->> 'name', name), role = coalesce(profile ->> 'role', role),
      city = coalesce(profile ->> 'city', city), whatsapp_number = coalesce(profile ->> 'whatsapp_number', whatsapp_number),
      audience_views = coalesce((profile ->> 'audience_views')::int, audience_views), contacts = coalesce((profile ->> 'contacts')::int, contacts),
      business_name = coalesce(profile ->> 'business_name', business_name), payment_provider = coalesce(profile ->> 'payment_provider', payment_provider),
      payment_number = coalesce(profile ->> 'payment_number', payment_number), balance_leones = coalesce((profile ->> 'balance_leones')::numeric, balance_leones)
    where id = existing.id returning * into result;
  else
    insert into public.profiles (auth_id, name, phone, role, city, whatsapp_number, audience_views, contacts, business_name, payment_provider, payment_number, referral_code, balance_leones)
    values (auth.uid(), profile ->> 'name', profile ->> 'phone', profile ->> 'role', coalesce(profile ->> 'city','Freetown'), profile ->> 'whatsapp_number',
      coalesce((profile ->> 'audience_views')::int,0), coalesce((profile ->> 'contacts')::int,0), profile ->> 'business_name',
      coalesce(profile ->> 'payment_provider','orangeMoney'), profile ->> 'payment_number', profile ->> 'referral_code', coalesce((profile ->> 'balance_leones')::numeric,0))
    returning * into result;
  end if;
  return result;
end;
`;
revoke all on function public.claim_profile(jsonb) from public;
grant execute on function public.claim_profile(jsonb) to authenticated;
