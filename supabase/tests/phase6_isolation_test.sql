-- =====================================================================
-- Phase 6: data isolation test for ALL 12 tables and ALL functions.
-- Local test only (supabase/tests/local_auth_stub.sql + migrations
-- 0001–0009). NEVER run on the real Supabase project.
--
-- Ali owns one row in every table. Siti (another student) and anon
-- (not signed in) try to read, change, delete and fake rows. Every check
-- is written to `results` with the expected value; the summary at the end
-- must show 0 FAIL.
-- =====================================================================
\set ON_ERROR_STOP 1
\set ali '11111111-1111-1111-1111-111111111111'
\set siti '22222222-2222-2222-2222-222222222222'

insert into auth.users(id, email) values (:'ali', 'ali@siswa.upsi.edu.my'), (:'siti', 'siti@siswa.upsi.edu.my');

create temp table results(n serial, test text, expected text, actual text);
grant all on results to authenticated, anon;
grant usage on sequence results_n_seq to authenticated, anon;

-- ---------------------------------------------------------- Ali's data
set role authenticated;
set request.jwt.claim.sub = :'ali';
insert into categories(id, user_id, name, type, icon) values ('a0000000-0000-0000-0000-000000000001', :'ali', 'Ali gym', 'expense', 'more_horiz');
insert into semester_plans(id, name, start_date, end_date, tuition_fees, accommodation_fees, internet_monthly)
  values ('a0000000-0000-0000-0000-000000000002', 'Sem 7', '2026-12-03', '2027-04-03', 1350, 550, 50);
insert into transactions(id, type, amount, category_id, title, transaction_date)
  select 'a0000000-0000-0000-0000-000000000003', 'income', 3350, id, 'PTPTN', '2026-12-03' from categories where key = 'ptptn' and user_id is null;
insert into allowance_periods(id, source, amount, received_date, next_allowance_date, income_transaction_id, semester_plan_id)
  values ('a0000000-0000-0000-0000-000000000004', 'ptptn', 3350, '2026-12-03', '2027-04-03',
          'a0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000002');
insert into monthly_budgets(id, month, limit_amount, is_auto) values ('a0000000-0000-0000-0000-000000000005', '2026-12-01', 600, true);
insert into savings_goals(id, name, target_amount) values ('a0000000-0000-0000-0000-000000000006', 'Laptop', 2500);
insert into savings_contributions(id, goal_id, amount, contribution_date) values ('a0000000-0000-0000-0000-000000000007', 'a0000000-0000-0000-0000-000000000006', 50, '2026-12-04');
insert into notifications(id, type, title, message, dedupe_key) values ('a0000000-0000-0000-0000-000000000008', 'info', 'Hi', 'Hi', 'ali-1');
insert into quiz_results(id, quiz_key, score, total) values ('a0000000-0000-0000-0000-000000000009', 'budget_basics', 4, 5);
insert into recurring_transactions(id, type, amount, category_id, frequency, start_date, next_due_date, title)
  select 'a0000000-0000-0000-0000-00000000000a', 'expense', 35, id, 'monthly', '2026-12-01', '2027-01-01', 'Phone' from categories where key = 'campus_food' and user_id is null;
insert into shared_expenses(id, description, expense_type, total_amount, participants, share_amount)
  values ('a0000000-0000-0000-0000-00000000000b', 'Rent', 'house_rental', 900, 3, 300);
reset role;

-- Rows Ali owns before Siti's attacks (compared again after them).
create temp table ali_before as
  select 'categories' t, count(*) c from categories where user_id = :'ali'
  union all select 'semester_plans', count(*) from semester_plans where user_id = :'ali'
  union all select 'transactions', count(*) from transactions where user_id = :'ali'
  union all select 'allowance_periods', count(*) from allowance_periods where user_id = :'ali'
  union all select 'monthly_budgets', count(*) from monthly_budgets where user_id = :'ali'
  union all select 'savings_goals', count(*) from savings_goals where user_id = :'ali'
  union all select 'savings_contributions', count(*) from savings_contributions where user_id = :'ali'
  union all select 'notifications', count(*) from notifications where user_id = :'ali'
  union all select 'quiz_results', count(*) from quiz_results where user_id = :'ali'
  union all select 'recurring_transactions', count(*) from recurring_transactions where user_id = :'ali'
  union all select 'shared_expenses', count(*) from shared_expenses where user_id = :'ali'
  union all select 'profiles', count(*) from profiles where id = :'ali';

-- ------------------------------------------- Siti: read / change / delete
set role authenticated;
set request.jwt.claim.sub = :'siti';
do $$
declare
  t text;
  n int;
  owner_col text;
begin
  foreach t in array array['categories','semester_plans','transactions','allowance_periods','monthly_budgets',
                           'savings_goals','savings_contributions','notifications','quiz_results',
                           'recurring_transactions','shared_expenses'] loop
    -- categories: system rows (user_id NULL) are shared on purpose; only owned rows count.
    execute format('select count(*) from public.%I where user_id is not null', t) into n;
    insert into results(test, expected, actual) values ('Siti reads Ali ' || t, '0', n::text);
    execute format('update public.%I set user_id = user_id where user_id is not null', t);
    get diagnostics n = row_count;
    insert into results(test, expected, actual) values ('Siti updates Ali ' || t, '0', n::text);
    execute format('delete from public.%I where user_id is not null', t);
    get diagnostics n = row_count;
    insert into results(test, expected, actual) values ('Siti deletes Ali ' || t, '0', n::text);
  end loop;

  select count(*) into n from public.profiles;
  insert into results(test, expected, actual) values ('Siti reads profiles (own only)', '1', n::text);
  update public.profiles set full_name = 'hacked' where id = '11111111-1111-1111-1111-111111111111';
  get diagnostics n = row_count;
  insert into results(test, expected, actual) values ('Siti updates Ali profile', '0', n::text);
end $$;

-- Siti tries to create rows owned by Ali, or linked to Ali's rows.
do $$
declare
  ali uuid := '11111111-1111-1111-1111-111111111111';
  food uuid := (select id from public.categories where key = 'campus_food' and user_id is null);
  procedure_name text;
begin
  begin
    insert into public.transactions(user_id, type, amount, category_id, title) values (ali, 'expense', 1, food, 'fake');
    insert into results(test, expected, actual) values ('Siti inserts transaction as Ali', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti inserts transaction as Ali', 'blocked', 'blocked');
  end;
  begin
    insert into public.categories(user_id, name, type) values (ali, 'fake', 'expense');
    insert into results(test, expected, actual) values ('Siti inserts category as Ali', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti inserts category as Ali', 'blocked', 'blocked');
  end;
  begin
    insert into public.savings_contributions(goal_id, amount) values ('a0000000-0000-0000-0000-000000000006', 1);
    insert into results(test, expected, actual) values ('Siti adds money to Ali goal', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti adds money to Ali goal', 'blocked', 'blocked');
  end;
  begin
    insert into public.transactions(type, amount, category_id, title) values ('expense', 1, 'a0000000-0000-0000-0000-000000000001', 'x');
    insert into results(test, expected, actual) values ('Siti uses Ali custom category', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti uses Ali custom category', 'blocked', 'blocked');
  end;
  begin
    insert into public.allowance_periods(source, amount, received_date, next_allowance_date, semester_plan_id)
      values ('ptptn', 1, '2026-12-01', '2027-01-01', 'a0000000-0000-0000-0000-000000000002');
    insert into results(test, expected, actual) values ('Siti links allowance to Ali plan', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti links allowance to Ali plan', 'blocked', 'blocked');
  end;
  begin
    perform public.delete_allowance_period('a0000000-0000-0000-0000-000000000004', true);
    insert into results(test, expected, actual) values ('Siti deletes Ali allowance (function)', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti deletes Ali allowance (function)', 'blocked', 'blocked');
  end;
  begin
    insert into public.monthly_budgets(month, category_id, limit_amount)
      values ('2026-12-01', 'a0000000-0000-0000-0000-000000000001', 10);
    insert into results(test, expected, actual) values ('Siti budgets on Ali custom category', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti budgets on Ali custom category', 'blocked', 'blocked');
  end;
  begin
    insert into public.monthly_budgets(month, category_id, limit_amount)
      select '2026-12-01', id, 10 from public.categories where key = 'ptptn' and user_id is null;
    insert into results(test, expected, actual) values ('Siti budgets on an income category', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti budgets on an income category', 'blocked', 'blocked');
  end;
  begin
    insert into public.transactions(type, amount, category_id, title, recurring_id)
      values ('expense', 1, food, 'x', 'a0000000-0000-0000-0000-00000000000a');
    insert into results(test, expected, actual) values ('Siti links transaction to Ali recurring', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti links transaction to Ali recurring', 'blocked', 'blocked');
  end;
  begin
    insert into public.transactions(type, amount, category_id, title, shared_expense_id)
      values ('expense', 1, food, 'x', 'a0000000-0000-0000-0000-00000000000b');
    insert into results(test, expected, actual) values ('Siti links transaction to Ali shared expense', 'blocked', 'ALLOWED');
  exception when others then
    insert into results(test, expected, actual) values ('Siti links transaction to Ali shared expense', 'blocked', 'blocked');
  end;
  perform public.reset_my_data();  -- must only touch Siti's own (empty) data
end $$;
reset role;

-- ---------------------------------------------------------- anon
set role anon;
set request.jwt.claim.sub = '';
do $$
declare
  t text;
  n int;
begin
  foreach t in array array['profiles','categories','semester_plans','transactions','allowance_periods','monthly_budgets',
                           'savings_goals','savings_contributions','notifications','quiz_results',
                           'recurring_transactions','shared_expenses'] loop
    begin
      execute format('select count(*) from public.%I', t) into n;
      insert into results(test, expected, actual) values ('anon reads ' || t, 'denied', 'read ' || n || ' rows');
    exception when insufficient_privilege then
      insert into results(test, expected, actual) values ('anon reads ' || t, 'denied', 'denied');
    end;
  end loop;
  begin
    perform public.reset_my_data();
    insert into results(test, expected, actual) values ('anon calls reset_my_data', 'denied', 'ALLOWED');
  exception when insufficient_privilege then
    insert into results(test, expected, actual) values ('anon calls reset_my_data', 'denied', 'denied');
  end;
  begin
    perform public.delete_allowance_period('a0000000-0000-0000-0000-000000000004', true);
    insert into results(test, expected, actual) values ('anon calls delete_allowance_period', 'denied', 'ALLOWED');
  exception when insufficient_privilege then
    insert into results(test, expected, actual) values ('anon calls delete_allowance_period', 'denied', 'denied');
  end;
  begin
    perform public.delete_my_account();
    insert into results(test, expected, actual) values ('anon calls delete_my_account', 'denied', 'ALLOWED');
  exception when insufficient_privilege then
    insert into results(test, expected, actual) values ('anon calls delete_my_account', 'denied', 'denied');
  end;
end $$;
reset role;

-- Signed-in role without a user id (expired/invalid token) cannot delete anything.
set role authenticated;
set request.jwt.claim.sub = '';
do $$
begin
  perform public.delete_my_account();
  insert into results(test, expected, actual) values ('no user id calls delete_my_account', 'blocked', 'ALLOWED');
exception when others then
  insert into results(test, expected, actual) values ('no user id calls delete_my_account', 'blocked', 'blocked');
end $$;
reset role;

-- --------------------------------------- Ali's data after all attacks
insert into results(test, expected, actual)
  select 'Ali rows unchanged: ' || b.t, b.c::text, coalesce(a.c, 0)::text
  from ali_before b
  left join (
    select 'categories' t, count(*) c from categories where user_id = :'ali'
    union all select 'semester_plans', count(*) from semester_plans where user_id = :'ali'
    union all select 'transactions', count(*) from transactions where user_id = :'ali'
    union all select 'allowance_periods', count(*) from allowance_periods where user_id = :'ali'
    union all select 'monthly_budgets', count(*) from monthly_budgets where user_id = :'ali'
    union all select 'savings_goals', count(*) from savings_goals where user_id = :'ali'
    union all select 'savings_contributions', count(*) from savings_contributions where user_id = :'ali'
    union all select 'notifications', count(*) from notifications where user_id = :'ali'
    union all select 'quiz_results', count(*) from quiz_results where user_id = :'ali'
    union all select 'recurring_transactions', count(*) from recurring_transactions where user_id = :'ali'
    union all select 'shared_expenses', count(*) from shared_expenses where user_id = :'ali'
    union all select 'profiles', count(*) from profiles where id = :'ali'
  ) a on a.t = b.t;
insert into results(test, expected, actual)
  select 'Ali profile name unchanged', 'not hacked', case when full_name = 'hacked' then 'HACKED' else 'not hacked' end
  from profiles where id = :'ali';

-- -------------------------------------------- Siti deletes her account
set role authenticated;
set request.jwt.claim.sub = :'siti';
select public.delete_my_account();
reset role;
insert into results(test, expected, actual)
  select 'Siti account deleted', '0', count(*)::text from auth.users where id = :'siti';
insert into results(test, expected, actual)
  select 'Ali still has his account after Siti deletes hers', '1', count(*)::text from auth.users where id = :'ali';
insert into results(test, expected, actual)
  select 'Ali transactions untouched by Siti delete', '1', count(*)::text from transactions where user_id = :'ali';

-- --------------------------------------------- Ali deletes his account
set role authenticated;
set request.jwt.claim.sub = :'ali';
select public.delete_my_account();
reset role;
insert into results(test, expected, actual)
  select 'Ali account deleted', '0', count(*)::text from auth.users where id = :'ali';
insert into results(test, expected, actual)
  select 'Ali rows left in all tables', '0', (
    (select count(*) from categories where user_id = :'ali') + (select count(*) from semester_plans where user_id = :'ali') +
    (select count(*) from transactions where user_id = :'ali') + (select count(*) from allowance_periods where user_id = :'ali') +
    (select count(*) from monthly_budgets where user_id = :'ali') + (select count(*) from savings_goals where user_id = :'ali') +
    (select count(*) from savings_contributions where user_id = :'ali') + (select count(*) from notifications where user_id = :'ali') +
    (select count(*) from quiz_results where user_id = :'ali') + (select count(*) from recurring_transactions where user_id = :'ali') +
    (select count(*) from shared_expenses where user_id = :'ali') + (select count(*) from profiles where id = :'ali')
  )::text;
insert into results(test, expected, actual)
  select 'System categories kept', 'yes', case when count(*) > 0 then 'yes' else 'NO' end from categories where user_id is null;

-- ---------------------------------------------------------- report
\echo
\echo ===================== RESULTS =====================
select n, test, expected, actual, case when expected = actual then 'PASS' else 'FAIL' end as result from results order by n;
\echo ===================== SUMMARY =====================
select count(*) filter (where expected = actual) as pass, count(*) filter (where expected <> actual) as fail, count(*) as total from results;
