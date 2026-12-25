-- =====================================================================
-- MyBudget — Migration 0009: delete my account (Phase 6)
--
-- Run ONCE, after 0001–0008:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- Adds one function (approved 04/12/2026). Running this file deletes
-- nothing; data is only deleted when a student confirms "Delete account"
-- in the app.
--
--   delete_my_account()
--     Deletes ALL of the signed-in student's records (same order as
--     reset_my_data), their profile, and finally their login account in
--     auth.users. It can only ever delete the account of the student who
--     calls it (auth.uid()); there is no parameter to name another user.
--
-- Why SECURITY DEFINER: a student is not allowed to touch auth.users
-- directly. The function runs as its owner for this one step, so the
-- service role key never has to be in the app. search_path is empty and
-- every name is schema-qualified, so the function cannot be redirected.
--
-- Also fixes two ownership gaps found by the Phase 6 isolation test
-- (supabase/tests/phase6_isolation_test.sql). Foreign keys do not check
-- who owns the linked row, so:
--   * an allowance could be linked to another student's semester plan;
--   * a monthly budget could point to another student's own category
--     (or to an income category).
-- Both are now rejected by triggers. No other student's data could be
-- read through them, but the link was wrong (e.g. the other student
-- deleting their category would delete the budget too). Existing rows
-- are not changed.
-- =====================================================================

begin;

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not signed in' using errcode = '42501';
  end if;

  perform public.reset_my_data();               -- all records, in a safe order
  delete from public.profiles where id = v_uid;  -- the student profile
  delete from auth.users where id = v_uid;       -- the login account (sessions go with it)
end;
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- ---------------------------------------------------------------------
-- Ownership fix 1: allowance -> semester plan
-- ---------------------------------------------------------------------
create or replace function public.validate_allowance_links()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.income_transaction_id is not null and not exists (
       select 1 from public.transactions t
       where t.id = new.income_transaction_id
         and t.user_id = new.user_id
         and t.type = 'income') then
    raise exception 'Linked income record does not belong to this user';
  end if;
  if new.semester_plan_id is not null and not exists (
       select 1 from public.semester_plans p
       where p.id = new.semester_plan_id and p.user_id = new.user_id) then
    raise exception 'Semester plan does not belong to this user';
  end if;
  return new;
end;
$$;

drop trigger if exists allowance_periods_validate_links on public.allowance_periods;
create trigger allowance_periods_validate_links
  before insert or update of income_transaction_id, semester_plan_id, user_id on public.allowance_periods
  for each row execute function public.validate_allowance_links();

-- ---------------------------------------------------------------------
-- Ownership fix 2: monthly budget -> category (own or system, expense)
-- ---------------------------------------------------------------------
create or replace function public.validate_budget_category()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.category_id is not null and not exists (
       select 1 from public.categories c
       where c.id = new.category_id
         and (c.user_id is null or c.user_id = new.user_id)
         and c.type = 'expense') then
    raise exception 'Budget category not found';
  end if;
  return new;
end;
$$;

drop trigger if exists monthly_budgets_validate_category on public.monthly_budgets;
create trigger monthly_budgets_validate_category
  before insert or update of category_id, user_id on public.monthly_budgets
  for each row execute function public.validate_budget_category();

commit;
