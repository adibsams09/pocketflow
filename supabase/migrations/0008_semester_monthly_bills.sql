-- =====================================================================
-- MyBudget — Migration 0008: monthly bills in the semester plan
--
-- Run ONCE, after 0001–0007:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- Adds four columns (approved 03/12/2026). No data is deleted or changed.
-- Amounts are PER MONTH; MyBudget multiplies them by the semester length.
--   internet_monthly   internet / WiFi
--   utilities_monthly  water and electricity
--   phone_monthly      phone / mobile data plan
--   other_monthly      any other fixed monthly cost
-- =====================================================================

begin;

alter table public.semester_plans
  add column if not exists internet_monthly numeric(12,2) not null default 0 check (internet_monthly >= 0),
  add column if not exists utilities_monthly numeric(12,2) not null default 0 check (utilities_monthly >= 0),
  add column if not exists phone_monthly numeric(12,2) not null default 0 check (phone_monthly >= 0),
  add column if not exists other_monthly numeric(12,2) not null default 0 check (other_monthly >= 0);

commit;
