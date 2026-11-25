-- =====================================================================
-- MyBudget — Initial database schema
-- Migration: 0001_initial_schema.sql
--
-- Run ONCE on a fresh Supabase project:
--   Supabase Dashboard -> SQL Editor -> New query -> paste -> Run
--
-- This script only CREATES objects. It does not drop or delete anything.
-- Everything runs inside one transaction: if any statement fails,
-- nothing is applied.
--
-- Money is stored as numeric(12,2) (exact decimal, never float).
-- Every user-owned table has Row Level Security (RLS) so a student can
-- only read and change their own rows.
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- Helper: keep updated_at current on every UPDATE
-- ---------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------
-- 1. profiles — one row per student, same id as auth.users
-- ---------------------------------------------------------------------
create table public.profiles (
  id                    uuid primary key references auth.users (id) on delete cascade,
  full_name             text not null check (char_length(btrim(full_name)) between 2 and 100),
  email                 text not null,
  university            text not null check (char_length(btrim(university)) between 2 and 150),
  programme             text not null check (char_length(btrim(programme)) between 2 and 150),
  year_of_study         smallint not null check (year_of_study between 1 and 7),
  current_semester      smallint not null check (current_semester between 1 and 14),
  main_financial_source text not null check (main_financial_source in (
                          'ptptn', 'scholarship', 'family_allowance', 'part_time_job',
                          'internship_allowance', 'financial_aid', 'personal_savings', 'other')),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Create the profile automatically when a user signs up.
-- The app sends the academic details as sign-up metadata.
-- Defaults are used if metadata is missing (e.g. user created from the
-- dashboard) so sign-up never fails; the student can edit them later.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  insert into public.profiles (
    id, full_name, email, university, programme,
    year_of_study, current_semester, main_financial_source
  ) values (
    new.id,
    coalesce(nullif(btrim(meta ->> 'full_name'), ''), split_part(new.email, '@', 1)),
    new.email,
    coalesce(nullif(btrim(meta ->> 'university'), ''), 'Not set'),
    coalesce(nullif(btrim(meta ->> 'programme'), ''), 'Not set'),
    coalesce(nullif(meta ->> 'year_of_study', '')::smallint, 1),
    coalesce(nullif(meta ->> 'current_semester', '')::smallint, 1),
    coalesce(nullif(meta ->> 'main_financial_source', ''), 'other')
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------
-- 2. categories — system defaults (user_id NULL) + user's own
-- ---------------------------------------------------------------------
create table public.categories (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid references auth.users (id) on delete cascade,  -- NULL = system category
  type          text not null check (type in ('income', 'expense')),
  key           text,                                                -- stable key for system categories
  name          text not null check (char_length(btrim(name)) between 1 and 50),
  icon          text not null default 'more_horiz',
  is_essential  boolean not null default false,                      -- used by Survival Mode / Insights
  sort_order    integer not null default 0,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create unique index categories_system_key_uq on public.categories (key) where user_id is null;
create unique index categories_user_name_uq on public.categories (user_id, type, lower(name)) where user_id is not null;

create trigger categories_set_updated_at
  before update on public.categories
  for each row execute function public.set_updated_at();

-- Default student categories
insert into public.categories (user_id, type, key, name, icon, is_essential, sort_order) values
  -- Income
  (null, 'income', 'ptptn',                'PTPTN',                 'account_balance',        false, 1),
  (null, 'income', 'scholarship',          'Scholarship',           'school',                 false, 2),
  (null, 'income', 'family_allowance',     'Family Allowance',      'family_restroom',        false, 3),
  (null, 'income', 'part_time_job',        'Part-Time Job',         'work_outline',           false, 4),
  (null, 'income', 'internship_allowance', 'Internship Allowance',  'badge',                  false, 5),
  (null, 'income', 'financial_aid',        'Financial Aid',         'volunteer_activism',     false, 6),
  (null, 'income', 'personal_savings',     'Personal Savings',      'savings',                false, 7),
  (null, 'income', 'other_income',         'Other Income',          'more_horiz',             false, 8),
  -- Expense
  (null, 'expense', 'campus_food',         'Campus Food and Drinks', 'restaurant',            true,  1),
  (null, 'expense', 'tuition_fees',        'Tuition Fees',           'school',                true,  2),
  (null, 'expense', 'hostel_fees',         'College or Hostel Fees', 'apartment',             true,  3),
  (null, 'expense', 'house_rental',        'House Rental',           'home',                  true,  4),
  (null, 'expense', 'books_stationery',    'Books and Stationery',   'menu_book',             true,  5),
  (null, 'expense', 'assignment_printing', 'Assignment Printing',    'print',                 true,  6),
  (null, 'expense', 'academic_equipment',  'Academic Equipment',     'laptop',                true,  7),
  (null, 'expense', 'transportation',      'Transportation',         'directions_bus',        true,  8),
  (null, 'expense', 'travel_home',         'Travelling Back Home',   'luggage',               false, 9),
  (null, 'expense', 'internet_data',       'Internet and Mobile Data','wifi',                 true,  10),
  (null, 'expense', 'groceries',           'Groceries',              'shopping_cart',         true,  11),
  (null, 'expense', 'entertainment',       'Entertainment',          'movie',                 false, 12),
  (null, 'expense', 'personal_care',       'Personal Care',          'spa',                   true,  13),
  (null, 'expense', 'healthcare',          'Healthcare',             'local_hospital',        true,  14),
  (null, 'expense', 'emergency',           'Emergency Expenses',     'emergency',             true,  15),
  (null, 'expense', 'other_expense',       'Other Expenses',         'more_horiz',            false, 16);

-- ---------------------------------------------------------------------
-- 3. shared_expenses — Shared Expense Calculator history
-- ---------------------------------------------------------------------
create table public.shared_expenses (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null default auth.uid() references auth.users (id) on delete cascade,
  description     text not null check (char_length(btrim(description)) between 1 and 100),
  expense_type    text not null check (expense_type in (
                    'house_rental', 'electricity', 'water', 'internet', 'groceries',
                    'group_meal', 'group_assignment', 'other')),
  total_amount    numeric(12,2) not null check (total_amount > 0),
  participants    integer not null check (participants between 2 and 50),
  share_amount    numeric(12,2) not null check (share_amount > 0),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create trigger shared_expenses_set_updated_at
  before update on public.shared_expenses
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- 4. transactions — income and expense records
-- ---------------------------------------------------------------------
create table public.transactions (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type               text not null check (type in ('income', 'expense')),
  category_id        uuid not null references public.categories (id) on delete restrict,
  amount             numeric(12,2) not null check (amount > 0),
  title              text not null check (char_length(btrim(title)) between 1 and 100),
  note               text check (note is null or char_length(note) <= 500),
  transaction_date   date not null default current_date,
  source             text not null default 'manual' check (source in ('manual', 'shared_expense')),
  shared_expense_id  uuid references public.shared_expenses (id) on delete set null,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create index transactions_user_date_idx on public.transactions (user_id, transaction_date desc);
create index transactions_category_idx on public.transactions (category_id);
-- A shared expense can be saved as an expense only once (prevents duplicates)
create unique index transactions_shared_expense_uq on public.transactions (shared_expense_id)
  where shared_expense_id is not null;

create trigger transactions_set_updated_at
  before update on public.transactions
  for each row execute function public.set_updated_at();

-- The category must match the transaction type and must be a system
-- category or one owned by the same user.
create or replace function public.validate_transaction_category()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  cat record;
begin
  select type, user_id into cat from public.categories where id = new.category_id;
  if not found then
    raise exception 'Category not found';
  end if;
  if cat.type <> new.type then
    raise exception 'Category type (%) does not match transaction type (%)', cat.type, new.type;
  end if;
  if cat.user_id is not null and cat.user_id <> new.user_id then
    raise exception 'Category does not belong to this user';
  end if;
  return new;
end;
$$;

create trigger transactions_validate_category
  before insert or update of category_id, type, user_id on public.transactions
  for each row execute function public.validate_transaction_category();

-- ---------------------------------------------------------------------
-- 5. monthly_budgets — overall limit (category_id NULL) or per category
-- ---------------------------------------------------------------------
create table public.monthly_budgets (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users (id) on delete cascade,
  month         date not null check (extract(day from month) = 1),  -- first day of month
  category_id   uuid references public.categories (id) on delete cascade,
  limit_amount  numeric(12,2) not null check (limit_amount > 0),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create unique index monthly_budgets_overall_uq on public.monthly_budgets (user_id, month) where category_id is null;
create unique index monthly_budgets_category_uq on public.monthly_budgets (user_id, month, category_id) where category_id is not null;

create trigger monthly_budgets_set_updated_at
  before update on public.monthly_budgets
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- 6. semester_plans — Semester Financial Planner
-- ---------------------------------------------------------------------
create table public.semester_plans (
  id                        uuid primary key default gen_random_uuid(),
  user_id                   uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name                      text not null check (char_length(btrim(name)) between 1 and 60),
  start_date                date not null,
  end_date                  date not null,
  semester_allowance        numeric(12,2) not null default 0 check (semester_allowance >= 0),
  ptptn_scholarship_amount  numeric(12,2) not null default 0 check (ptptn_scholarship_amount >= 0),
  tuition_fees              numeric(12,2) not null default 0 check (tuition_fees >= 0),
  accommodation_fees        numeric(12,2) not null default 0 check (accommodation_fees >= 0),
  other_commitments         numeric(12,2) not null default 0 check (other_commitments >= 0),
  emergency_savings         numeric(12,2) not null default 0 check (emergency_savings >= 0),
  is_active                 boolean not null default false,
  created_at                timestamptz not null default now(),
  updated_at                timestamptz not null default now(),
  check (end_date > start_date)
);

-- Only one active semester per student
create unique index semester_plans_one_active_uq on public.semester_plans (user_id) where is_active;

create trigger semester_plans_set_updated_at
  before update on public.semester_plans
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- 7. allowance_periods — Smart Student Allowance Tracker
-- ---------------------------------------------------------------------
create table public.allowance_periods (
  id                     uuid primary key default gen_random_uuid(),
  user_id                uuid not null default auth.uid() references auth.users (id) on delete cascade,
  semester_plan_id       uuid references public.semester_plans (id) on delete set null,
  source                 text not null check (source in (
                           'ptptn', 'scholarship', 'family_allowance', 'part_time_job',
                           'internship_allowance', 'financial_aid', 'personal_savings', 'other')),
  amount                 numeric(12,2) not null check (amount > 0),
  received_date          date not null,
  next_allowance_date    date not null,
  commitments            numeric(12,2) not null default 0 check (commitments >= 0),
  reserved_savings       numeric(12,2) not null default 0 check (reserved_savings >= 0),
  -- Optional link to the income transaction recorded for this allowance,
  -- so the same money is never counted twice.
  income_transaction_id  uuid unique references public.transactions (id) on delete set null,
  note                   text check (note is null or char_length(note) <= 300),
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now(),
  check (next_allowance_date > received_date)
);

create index allowance_periods_user_idx on public.allowance_periods (user_id, received_date desc);

create trigger allowance_periods_set_updated_at
  before update on public.allowance_periods
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- 8. savings_goals and savings_contributions
-- ---------------------------------------------------------------------
create table public.savings_goals (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name           text not null check (char_length(btrim(name)) between 1 and 60),
  template_key   text,  -- e.g. 'new_laptop', 'emergency_fund' (NULL = custom)
  target_amount  numeric(12,2) not null check (target_amount > 0),
  target_date    date,
  is_completed   boolean not null default false,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create trigger savings_goals_set_updated_at
  before update on public.savings_goals
  for each row execute function public.set_updated_at();

create table public.savings_contributions (
  id                 uuid primary key default gen_random_uuid(),
  user_id            uuid not null default auth.uid() references auth.users (id) on delete cascade,
  goal_id            uuid not null references public.savings_goals (id) on delete cascade,
  amount             numeric(12,2) not null check (amount > 0),
  contribution_date  date not null default current_date,
  note               text check (note is null or char_length(note) <= 200),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create index savings_contributions_goal_idx on public.savings_contributions (goal_id);

create trigger savings_contributions_set_updated_at
  before update on public.savings_contributions
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------
-- 9. notifications — in-app alerts (dedupe_key prevents duplicates)
-- ---------------------------------------------------------------------
create table public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  type        text not null check (type in (
                'budget_80', 'budget_100', 'budget_exceeded', 'low_allowance',
                'savings_deadline', 'semester_deadline', 'info')),
  title       text not null,
  message     text not null,
  dedupe_key  text not null,   -- e.g. 'budget_80:2026-11:overall'
  is_read     boolean not null default false,
  created_at  timestamptz not null default now(),
  unique (user_id, dedupe_key)
);

create index notifications_user_created_idx on public.notifications (user_id, created_at desc);

-- ---------------------------------------------------------------------
-- 10. quiz_results — Financial literacy quiz scores
--     (Article and quiz content is stored inside the app, not the DB.)
-- ---------------------------------------------------------------------
create table public.quiz_results (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users (id) on delete cascade,
  quiz_key      text not null,
  score         integer not null check (score >= 0),
  total         integer not null check (total > 0),
  completed_at  timestamptz not null default now(),
  check (score <= total)
);

create index quiz_results_user_idx on public.quiz_results (user_id, completed_at desc);

-- =====================================================================
-- ROW LEVEL SECURITY
-- =====================================================================
alter table public.profiles              enable row level security;
alter table public.categories            enable row level security;
alter table public.shared_expenses       enable row level security;
alter table public.transactions          enable row level security;
alter table public.monthly_budgets       enable row level security;
alter table public.semester_plans        enable row level security;
alter table public.allowance_periods     enable row level security;
alter table public.savings_goals         enable row level security;
alter table public.savings_contributions enable row level security;
alter table public.notifications         enable row level security;
alter table public.quiz_results          enable row level security;

-- profiles: read/update own row only. Insert is done by the trigger.
-- No delete policy: deleting the auth user cascades to the profile.
create policy "profiles_select_own" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- categories: everyone signed in can read system categories;
-- users manage only their own custom categories.
create policy "categories_select" on public.categories
  for select to authenticated using (user_id is null or (select auth.uid()) = user_id);
create policy "categories_insert_own" on public.categories
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "categories_update_own" on public.categories
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "categories_delete_own" on public.categories
  for delete to authenticated using ((select auth.uid()) = user_id);

-- Standard "owner only" policies for the remaining tables
do $$
declare
  t text;
begin
  foreach t in array array[
    'shared_expenses', 'transactions', 'monthly_budgets', 'semester_plans',
    'allowance_periods', 'savings_goals', 'notifications', 'quiz_results'
  ] loop
    execute format(
      'create policy "%1$s_select_own" on public.%1$I for select to authenticated using ((select auth.uid()) = user_id);', t);
    execute format(
      'create policy "%1$s_insert_own" on public.%1$I for insert to authenticated with check ((select auth.uid()) = user_id);', t);
    execute format(
      'create policy "%1$s_update_own" on public.%1$I for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);', t);
    execute format(
      'create policy "%1$s_delete_own" on public.%1$I for delete to authenticated using ((select auth.uid()) = user_id);', t);
  end loop;
end;
$$;

-- savings_contributions: owner only AND the goal must also be theirs
create policy "savings_contributions_select_own" on public.savings_contributions
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "savings_contributions_insert_own" on public.savings_contributions
  for insert to authenticated with check (
    (select auth.uid()) = user_id
    and exists (select 1 from public.savings_goals g
                where g.id = goal_id and g.user_id = (select auth.uid())));
create policy "savings_contributions_update_own" on public.savings_contributions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and exists (select 1 from public.savings_goals g
                where g.id = goal_id and g.user_id = (select auth.uid())));
create policy "savings_contributions_delete_own" on public.savings_contributions
  for delete to authenticated using ((select auth.uid()) = user_id);

-- =====================================================================
-- Table privileges for the signed-in role (RLS still applies on top).
-- The anonymous role gets nothing.
-- =====================================================================
grant usage on schema public to authenticated;
-- Students may only change their academic details, not id/email/timestamps.
grant select on public.profiles to authenticated;
grant update (full_name, university, programme, year_of_study, current_semester, main_financial_source)
  on public.profiles to authenticated;
grant select, insert, update, delete on
  public.categories, public.shared_expenses, public.transactions,
  public.monthly_budgets, public.semester_plans, public.allowance_periods,
  public.savings_goals, public.savings_contributions, public.notifications,
  public.quiz_results
  to authenticated;
revoke all on
  public.profiles, public.categories, public.shared_expenses, public.transactions,
  public.monthly_budgets, public.semester_plans, public.allowance_periods,
  public.savings_goals, public.savings_contributions, public.notifications,
  public.quiz_results
  from anon;

commit;
