-- =====================================================================
-- MyBudget — Migration 0004: allowance auto-renew (Phase 4.5)
--
-- Run ONCE, after 0001–0003:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- Adds two columns (no data is deleted, approved 30/11/2026):
--   allowance_periods.auto_renew   -- existing allowances keep false
--   profiles.last_budget_copy_month -- month when last month's budgets
--                                      were copied automatically, so a
--                                      student who deletes them is not
--                                      given them back again
-- =====================================================================

begin;

alter table public.allowance_periods
  add column auto_renew boolean not null default false;

alter table public.profiles
  add column last_budget_copy_month date;

grant update (last_budget_copy_month) on public.profiles to authenticated;

commit;
