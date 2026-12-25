-- =====================================================================
-- MyBudget — Migration 0005: delete allowance + reset my data (Phase 4.6)
--
-- Run ONCE, after 0001–0004:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- Adds two functions (approved 30/11/2026). No table is changed and no
-- data is deleted by running this file.
--
--   delete_allowance_period(allowance_id, delete_income)
--     Deletes one of the student's allowances, and (optionally) the
--     income record created for it. Expenses are never touched.
--     If the newest allowance is deleted, auto-renew is turned off on
--     the remaining allowances so the deleted one is not re-created.
--     Returns true when auto-renew was turned off.
--
--   reset_my_data()
--     Deletes ALL of the signed-in student's own records (transactions,
--     allowances, semester plans, budgets, savings, recurring, shared
--     expenses, notifications, quiz results, custom categories).
--     The account and profile are kept.
--
-- Both run as the CALLING student (security invoker), so Row Level
-- Security still applies: a student can never delete another student's
-- data. Each call is one transaction: everything succeeds or nothing
-- changes.
-- =====================================================================

begin;

create or replace function public.delete_allowance_period(
  p_allowance_id uuid,
  p_delete_income boolean default true
)
returns boolean
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_income uuid;
  v_received date;
  v_turned_off boolean := false;
begin
  if v_uid is null then
    raise exception 'Not signed in' using errcode = '42501';
  end if;

  select income_transaction_id, received_date
    into v_income, v_received
    from allowance_periods
   where id = p_allowance_id and user_id = v_uid;

  if not found then
    raise exception 'Allowance not found' using errcode = 'P0002';
  end if;

  delete from allowance_periods where id = p_allowance_id and user_id = v_uid;

  if p_delete_income and v_income is not null then
    delete from transactions where id = v_income and user_id = v_uid;
  end if;

  -- The newest allowance was deleted: stop the previous one renewing
  -- into the same period again.
  if not exists (
    select 1 from allowance_periods where user_id = v_uid and received_date >= v_received
  ) then
    update allowance_periods set auto_renew = false
     where user_id = v_uid and auto_renew;
    v_turned_off := found;
  end if;

  return v_turned_off;
end;
$$;

create or replace function public.reset_my_data()
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not signed in' using errcode = '42501';
  end if;

  -- Order matters: rows that point to others are removed first.
  delete from savings_contributions  where user_id = v_uid;
  delete from savings_goals          where user_id = v_uid;
  delete from allowance_periods      where user_id = v_uid;
  delete from monthly_budgets        where user_id = v_uid;
  delete from notifications          where user_id = v_uid;
  delete from quiz_results           where user_id = v_uid;
  delete from transactions           where user_id = v_uid;
  delete from recurring_transactions where user_id = v_uid;
  delete from shared_expenses        where user_id = v_uid;
  delete from semester_plans         where user_id = v_uid;
  delete from categories             where user_id = v_uid;  -- custom only; system categories have user_id NULL
end;
$$;

revoke all on function public.delete_allowance_period(uuid, boolean) from public, anon;
revoke all on function public.reset_my_data() from public, anon;
grant execute on function public.delete_allowance_period(uuid, boolean) to authenticated;
grant execute on function public.reset_my_data() to authenticated;

commit;
