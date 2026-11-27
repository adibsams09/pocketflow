-- =====================================================================
-- MyBudget — Migration 0002: recurring transactions
--
-- Run ONCE, after 0001_initial_schema.sql:
--   Supabase Dashboard -> SQL Editor -> New query -> paste -> Run
--
-- What it does (no data is deleted):
--   1. New table recurring_transactions (rent every month, data plan, ...)
--   2. transactions.recurring_id + a unique rule so the same recurring
--      item can never be recorded twice for the same date
--   3. Allows 'recurring' as a transaction source. The old CHECK rule is
--      dropped and re-created with the extra value (approved 27/11/2026);
--      existing rows are not touched.
--   4. Security fix found by local testing: links between a student's rows
--      (recurring_id, shared_expense_id, income_transaction_id) must point
--      to rows owned by the same student. Foreign keys alone do not check
--      ownership.
--
-- Everything runs in one transaction: if any step fails, nothing changes.
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- 1. recurring_transactions
-- ---------------------------------------------------------------------
create table public.recurring_transactions (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type           text not null check (type in ('income', 'expense')),
  category_id    uuid not null references public.categories (id) on delete restrict,
  amount         numeric(12,2) not null check (amount > 0),
  title          text not null check (char_length(btrim(title)) between 1 and 100),
  note           text check (note is null or char_length(note) <= 500),
  frequency      text not null check (frequency in ('weekly', 'monthly')),
  start_date     date not null,          -- first occurrence; also fixes the day of month / weekday
  next_due_date  date not null,          -- next date to be recorded
  is_active      boolean not null default true,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  check (next_due_date >= start_date)
);

create index recurring_transactions_due_idx
  on public.recurring_transactions (user_id, next_due_date) where is_active;

create trigger recurring_transactions_set_updated_at
  before update on public.recurring_transactions
  for each row execute function public.set_updated_at();

-- Same category rules as transactions (type must match, own or system category)
create trigger recurring_transactions_validate_category
  before insert or update of category_id, type, user_id on public.recurring_transactions
  for each row execute function public.validate_transaction_category();

-- ---------------------------------------------------------------------
-- 2. Link generated transactions to their recurring item
-- ---------------------------------------------------------------------
alter table public.transactions
  add column recurring_id uuid references public.recurring_transactions (id) on delete set null;

-- One record per recurring item per date. Manual transactions have
-- recurring_id NULL, and NULLs never clash, so they are not affected.
alter table public.transactions
  add constraint transactions_recurring_date_uq unique (recurring_id, transaction_date);

-- ---------------------------------------------------------------------
-- 3. Allow source = 'recurring'
-- ---------------------------------------------------------------------
alter table public.transactions drop constraint transactions_source_check;
alter table public.transactions
  add constraint transactions_source_check
  check (source in ('manual', 'shared_expense', 'recurring'));

-- ---------------------------------------------------------------------
-- 4. Ownership checks for links between rows
-- ---------------------------------------------------------------------
create or replace function public.validate_transaction_links()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.recurring_id is not null and not exists (
       select 1 from public.recurring_transactions r
       where r.id = new.recurring_id and r.user_id = new.user_id) then
    raise exception 'Recurring item does not belong to this user';
  end if;
  if new.shared_expense_id is not null and not exists (
       select 1 from public.shared_expenses s
       where s.id = new.shared_expense_id and s.user_id = new.user_id) then
    raise exception 'Shared expense does not belong to this user';
  end if;
  return new;
end;
$$;

create trigger transactions_validate_links
  before insert or update of recurring_id, shared_expense_id, user_id on public.transactions
  for each row execute function public.validate_transaction_links();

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
  return new;
end;
$$;

create trigger allowance_periods_validate_links
  before insert or update of income_transaction_id, user_id on public.allowance_periods
  for each row execute function public.validate_allowance_links();

-- ---------------------------------------------------------------------
-- Row Level Security: owner only
-- ---------------------------------------------------------------------
alter table public.recurring_transactions enable row level security;

create policy "recurring_transactions_select_own" on public.recurring_transactions
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "recurring_transactions_insert_own" on public.recurring_transactions
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "recurring_transactions_update_own" on public.recurring_transactions
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "recurring_transactions_delete_own" on public.recurring_transactions
  for delete to authenticated using ((select auth.uid()) = user_id);

grant select, insert, update, delete on public.recurring_transactions to authenticated;
revoke all on public.recurring_transactions from anon;

commit;
