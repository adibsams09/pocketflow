-- =====================================================================
-- MyBudget — Migration 0007: monthly savings target (Phase 5.2)
--
-- Run ONCE, after 0001–0006:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- Adds one column (approved 03/12/2026). No data is deleted or changed.
--   profiles.monthly_savings_target  amount the student wants to save each
--                                    month; NULL = follow MyBudget's
--                                    suggestion (updated automatically)
-- =====================================================================

begin;

alter table public.profiles
  add column if not exists monthly_savings_target numeric(12,2)
    check (monthly_savings_target is null or monthly_savings_target >= 0);

-- Students may change their own target only (Row Level Security applies).
grant update (monthly_savings_target) on public.profiles to authenticated;

commit;
