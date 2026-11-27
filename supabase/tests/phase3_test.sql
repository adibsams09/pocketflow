-- Local test for migration 0002 (run after local_auth_stub.sql, 0001 and 0002).
-- NEVER run on the real Supabase project: it creates fake users.
\set ON_ERROR_STOP 0
insert into auth.users(id,email,raw_user_meta_data) values
 ('11111111-1111-1111-1111-111111111111','ali@siswa.upsi.edu.my','{"full_name":"Ali Ahmad"}'),
 ('22222222-2222-2222-2222-222222222222','siti@student.um.edu.my', null);

set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
\echo --- Ali creates monthly rent recurring (expect INSERT):
insert into recurring_transactions(type, category_id, amount, title, frequency, start_date, next_due_date)
  select 'expense', id, 200, 'House rent', 'monthly', '2026-11-01', '2026-11-01' from categories where key='house_rental';
\echo --- recurring with income category on expense (expect ERROR type mismatch):
insert into recurring_transactions(type, category_id, amount, title, frequency, start_date, next_due_date)
  select 'expense', id, 50, 'bad', 'monthly', '2026-11-01', '2026-11-01' from categories where key='ptptn';
\echo --- invalid frequency (expect ERROR check):
insert into recurring_transactions(type, category_id, amount, title, frequency, start_date, next_due_date)
  select 'expense', id, 50, 'bad', 'daily', '2026-11-01', '2026-11-01' from categories where key='groceries';

\echo --- generate occurrence (expect INSERT 0 1):
insert into transactions(type, category_id, amount, title, transaction_date, source, recurring_id)
  select r.type, r.category_id, r.amount, r.title, '2026-11-01', 'recurring', r.id from recurring_transactions r
  on conflict (recurring_id, transaction_date) do nothing;
\echo --- same occurrence again (expect INSERT 0 0 = duplicate skipped):
insert into transactions(type, category_id, amount, title, transaction_date, source, recurring_id)
  select r.type, r.category_id, r.amount, r.title, '2026-11-01', 'recurring', r.id from recurring_transactions r
  on conflict (recurring_id, transaction_date) do nothing;
\echo --- two manual transactions on the same date (expect 2x INSERT, NULLs never clash):
insert into transactions(type, category_id, amount, title, transaction_date) select 'expense', id, 10, 'Lunch', '2026-11-01' from categories where key='campus_food';
insert into transactions(type, category_id, amount, title, transaction_date) select 'expense', id, 10, 'Lunch', '2026-11-01' from categories where key='campus_food';
\echo --- unknown source (expect ERROR check):
insert into transactions(type, category_id, amount, title, source) select 'expense', id, 10, 'x', 'bank_api' from categories where key='campus_food';

\echo --- notification dedupe (expect INSERT 0 1 then INSERT 0 0):
insert into notifications(type,title,message,dedupe_key) values ('budget_80','t','m','budget_80:2026-11:overall') on conflict (user_id, dedupe_key) do nothing;
insert into notifications(type,title,message,dedupe_key) values ('budget_80','t','m','budget_80:2026-11:overall') on conflict (user_id, dedupe_key) do nothing;

\echo --- monthly budgets: overall + category, duplicate overall (expect 2 INSERT then ERROR):
insert into monthly_budgets(month, limit_amount) values ('2026-11-01', 1000);
insert into monthly_budgets(month, category_id, limit_amount) select '2026-11-01', id, 300 from categories where key='campus_food';
insert into monthly_budgets(month, limit_amount) values ('2026-11-01', 900);

set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
\echo --- Siti sees recurring (expect 0):
select count(*) from recurring_transactions;
\echo --- Siti updates Ali recurring (expect UPDATE 0):
update recurring_transactions set amount = 1;
\echo --- Siti links her transaction to Ali recurring (expect ERROR does not belong):
reset role; select id as rid from recurring_transactions limit 1 \gset
set role authenticated; set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
insert into transactions(type, category_id, amount, title, transaction_date, source, recurring_id)
  select 'expense', id, 1, 'spoof', '2026-11-02', 'recurring', :'rid' from categories where key='house_rental';

set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
\echo --- Ali deletes recurring; generated transaction stays with recurring_id NULL (expect DELETE 1, then 1 row null):
delete from recurring_transactions;
select count(*) as generated_kept from transactions where source = 'recurring' and recurring_id is null;

\echo --- Siti links an allowance to Ali income transaction (expect ERROR does not belong):
reset role; select id as tid from transactions where user_id = '11111111-1111-1111-1111-111111111111' and type = 'expense' limit 1 \gset
set role authenticated; set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
insert into allowance_periods(source, amount, received_date, next_allowance_date, income_transaction_id)
  values ('other', 100, '2026-11-01', '2026-12-01', :'tid');
\echo --- Ali links allowance to his own EXPENSE (expect ERROR, must be income):
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
insert into allowance_periods(source, amount, received_date, next_allowance_date, income_transaction_id)
  values ('other', 100, '2026-11-01', '2026-12-01', :'tid');
\echo --- Ali records allowance with his own income link (expect INSERT):
insert into transactions(type, category_id, amount, title, transaction_date) select 'income', id, 800, 'Family', '2026-11-01' from categories where key='family_allowance' returning id as iid \gset
insert into allowance_periods(source, amount, received_date, next_allowance_date, income_transaction_id)
  values ('family_allowance', 800, '2026-11-01', '2026-12-01', :'iid');
