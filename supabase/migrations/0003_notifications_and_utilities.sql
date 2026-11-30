-- =====================================================================
-- MyBudget — Migration 0003: notification settings + Utilities category
--
-- Run ONCE, after 0001 and 0002:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- What it does (no data is deleted, approved 29/11/2026):
--   1. profiles: three notification settings, editable by the student
--   2. categories: new system expense category "Utilities (Electricity & Water)"
--      for the Shared Expense Calculator
-- Everything runs in one transaction: if any step fails, nothing changes.
-- =====================================================================

begin;

-- 1. Notification settings (one row per student, defaults ON at 9:00 pm)
alter table public.profiles
  add column notifications_enabled  boolean not null default true,
  add column daily_reminder_enabled boolean not null default true,
  add column daily_reminder_time    time    not null default '21:00';

grant update (notifications_enabled, daily_reminder_enabled, daily_reminder_time)
  on public.profiles to authenticated;

-- 2. Utilities category (skipped if it already exists)
insert into public.categories (user_id, type, key, name, icon, is_essential, sort_order)
values (null, 'expense', 'utilities', 'Utilities (Electricity & Water)', 'bolt', true, 17)
on conflict do nothing;

commit;
