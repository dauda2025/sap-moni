-- Sap Moni — table privileges for the API roles.
-- Tables created in the SQL Editor do not automatically get grants, without
-- which PostgREST returns 42501 "permission denied for table ...".
-- Run this in Dashboard -> SQL Editor (safe to re-run). Already included at
-- the end of schema.sql for fresh setups.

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
