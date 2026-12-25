-- Local test for migration 0005. NEVER run on the real Supabase project.
\set ON_ERROR_STOP 0
\set ali '11111111-1111-1111-1111-111111111111'
\set siti '22222222-2222-2222-2222-222222222222'
insert into auth.users(id,email) values (:'ali','ali@siswa.upsi.edu.my'), (:'siti','siti@siswa.upsi.edu.my');

-- ---------- Siti data (must survive everything Ali does) ----------
set role authenticated;
set request.jwt.claim.sub = :'siti';
insert into transactions(type, amount, category_id, transaction_date, title)
  select 'expense', 10, id, '2026-11-02', 'Siti lunch' from categories where user_id is null and type = 'expense' limit 1;
insert into allowance_periods(source, amount, received_date, next_allowance_date) values ('family_allowance', 500, '2026-11-01', '2026-12-01');
insert into categories(user_id, name, type, icon) values (:'siti', 'Siti custom', 'expense', 'more_horiz');

-- ---------- Ali ----------
set request.jwt.claim.sub = :'ali';
insert into categories(user_id, name, type, icon) values (:'ali', 'Ali custom', 'expense', 'more_horiz');
insert into transactions(id, type, amount, category_id, transaction_date, title, source)
  select 'aaaaaaaa-0000-0000-0000-000000000001', 'income', 800, id, '2026-10-01', 'Allowance Oct', 'manual' from categories where user_id is null and type = 'income' limit 1;
insert into transactions(id, type, amount, category_id, transaction_date, title, source)
  select 'aaaaaaaa-0000-0000-0000-000000000002', 'income', 800, id, '2026-11-01', 'Allowance Nov', 'manual' from categories where user_id is null and type = 'income' limit 1;
insert into transactions(type, amount, category_id, transaction_date, title)
  select 'expense', 12, id, '2026-11-03', 'Ali lunch' from categories where user_id is null and type = 'expense' limit 1;
insert into allowance_periods(id, source, amount, received_date, next_allowance_date, income_transaction_id, auto_renew)
  values ('bbbbbbbb-0000-0000-0000-000000000001', 'family_allowance', 800, '2026-10-01', '2026-11-01', 'aaaaaaaa-0000-0000-0000-000000000001', true),
         ('bbbbbbbb-0000-0000-0000-000000000002', 'family_allowance', 800, '2026-11-01', '2026-12-01', 'aaaaaaaa-0000-0000-0000-000000000002', true);

\echo --- 1. Ali cannot delete the allowance of Siti (expect ERROR Allowance not found):
select delete_allowance_period((select id from allowance_periods where amount = 500 limit 1), true);
reset role;
\echo --- (allowance of Siti still there: expect 1)
select count(*) from allowance_periods where user_id = :'siti';
set role authenticated;
set request.jwt.claim.sub = :'ali';

\echo --- 2. Delete the NEWEST allowance with its income (expect t = auto-renew turned off):
select delete_allowance_period('bbbbbbbb-0000-0000-0000-000000000002', true);
\echo --- Nov income gone, Oct income + lunch kept (expect Allowance Oct, Ali lunch):
select title from transactions order by transaction_date;
\echo --- remaining Oct allowance now has auto_renew = f:
select received_date, auto_renew from allowance_periods;

\echo --- 3. Delete with the box UNticked keeps the income (expect f, then Allowance Oct still listed):
select delete_allowance_period('bbbbbbbb-0000-0000-0000-000000000001', false);
select title from transactions where type = 'income';
\echo --- allowance count (expect 0):
select count(*) from allowance_periods;

\echo --- 4. Not signed in (expect ERROR Not signed in):
set request.jwt.claim.sub = '';
select reset_my_data();
set request.jwt.claim.sub = :'ali';

\echo --- 5. anon cannot call the functions (expect 2 x permission denied):
set role anon;
select reset_my_data();
select delete_allowance_period('bbbbbbbb-0000-0000-0000-000000000001', true);
set role authenticated;

\echo --- 6. Ali adds more data then resets
insert into semester_plans(name, start_date, end_date) values ('Sem 1', '2026-10-01', '2027-02-28');
insert into monthly_budgets(month, limit_amount) values ('2026-11-01', 600);
insert into savings_goals(name, target_amount) values ('Laptop', 2000);
insert into savings_contributions(goal_id, amount, contribution_date) select id, 50, '2026-11-05' from savings_goals;
insert into notifications(type, title, message, dedupe_key) values ('info', 'Test', 'Test', 'test-1');
insert into quiz_results(quiz_key, score, total) values ('budget_basics', 3, 5);
insert into recurring_transactions(type, amount, category_id, frequency, start_date, next_due_date, title)
  select 'expense', 30, id, 'monthly', '2026-11-01', '2026-12-01', 'Phone plan' from categories where user_id is null and type = 'expense' limit 1;
insert into transactions(type, amount, category_id, transaction_date, title)
  select 'expense', 5, id, '2026-11-06', 'Uses custom category' from categories where user_id = :'ali';
insert into shared_expenses(description, expense_type, total_amount, participants, share_amount) values ('Rent', 'house_rental', 900, 3, 300);
select reset_my_data();
\echo --- Ali rows left in every table (expect all 0):
reset role;
select 'transactions' t, count(*) from transactions where user_id = :'ali'
union all select 'allowance', count(*) from allowance_periods where user_id = :'ali'
union all select 'semester', count(*) from semester_plans where user_id = :'ali'
union all select 'budgets', count(*) from monthly_budgets where user_id = :'ali'
union all select 'goals', count(*) from savings_goals where user_id = :'ali'
union all select 'contributions', count(*) from savings_contributions where user_id = :'ali'
union all select 'notifications', count(*) from notifications where user_id = :'ali'
union all select 'quiz', count(*) from quiz_results where user_id = :'ali'
union all select 'recurring', count(*) from recurring_transactions where user_id = :'ali'
union all select 'shared', count(*) from shared_expenses where user_id = :'ali'
union all select 'custom categories', count(*) from categories where user_id = :'ali';
\echo --- profile kept (expect 1) and system categories kept (expect > 0):
select count(*) from profiles where id = :'ali';
select count(*) > 0 as system_categories_ok from categories where user_id is null;
\echo --- Siti untouched (expect transactions 1, allowance 1, custom categories 1):
select (select count(*) from transactions where user_id = :'siti') tx,
       (select count(*) from allowance_periods where user_id = :'siti') allowance,
       (select count(*) from categories where user_id = :'siti') cats;
