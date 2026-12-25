-- =====================================================================
-- MyBudget — Migration 0006: automatic monthly budgets (Phase 5.1)
--
-- Run ONCE, after 0001–0005:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- Adds two columns (approved 01/12/2026). No data is deleted or changed.
--   monthly_budgets.is_auto  true  = amount calculated by MyBudget and
--                                    updated automatically
--                            false = set or edited by the student (kept)
--   profiles.auto_budget     the student's on/off switch (default on)
-- Existing budgets stay as they are (is_auto = false).
-- =====================================================================

begin;

alter table public.monthly_budgets
  add column if not exists is_auto boolean not null default false;

alter table public.profiles
  add column if not exists auto_budget boolean not null default true;

-- Students may switch automatic budgets on/off for themselves only
-- (Row Level Security on profiles still applies).
grant update (auto_budget) on public.profiles to authenticated;

commit;
