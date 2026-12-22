-- Sap Moni trust & security migration.
-- Run once in Dashboard -> SQL Editor against the existing project
-- (it does NOT drop data). Fresh projects get all this from schema.sql.

-- Tracked advertiser links + click counts
alter table public.campaigns add column if not exists tracked_link text not null default '';
alter table public.campaigns add column if not exists link_clicks int not null default 0;

-- Anti-fraud data recorded on proof submission
alter table public.missions add column if not exists mission_code text;
alter table public.missions add column if not exists proof_flags jsonb not null default '[]'::jsonb;
alter table public.missions add column if not exists risk_score int not null default 0;

-- Perceptual hashes of submitted screenshots (duplicate/re-use detection)
create table if not exists public.proof_hashes (
  hash text primary key,
  publisher_id uuid references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.proof_hashes enable row level security;

drop policy if exists "read proof hashes" on public.proof_hashes;
create policy "read proof hashes" on public.proof_hashes
  for select using (true);

drop policy if exists "insert proof hashes" on public.proof_hashes;
create policy "insert proof hashes" on public.proof_hashes
  for insert with check (true);

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.proof_hashes to authenticated;

-- NOTE (production hardening): hashes are readable by any signed-in user so
-- the MVP client can compare candidates; move the comparison into a
-- SECURITY DEFINER function or an Edge Function before launch.
