-- Local test for migration 0006. NEVER run on the real Supabase project.
\set ON_ERROR_STOP 0
\set ali '11111111-1111-1111-1111-111111111111'
\set siti '22222222-2222-2222-2222-222222222222'
insert into auth.users(id,email) values (:'ali','ali@siswa.upsi.edu.my'), (:'siti','siti@siswa.upsi.edu.my');

\echo --- 1. new profile has auto_budget = t:
select auto_budget from profiles where id = :'ali';

set role authenticated;
set request.jwt.claim.sub = :'ali';

\echo --- 2. budget inserted without is_auto defaults to f; with is_auto = t is stored:
insert into monthly_budgets(month, limit_amount) values ('2026-12-01', 600);
insert into monthly_budgets(month, category_id, limit_amount, is_auto)
  select '2026-12-01', id, 180, true from categories where key = 'campus_food' and user_id is null;
select category_id is null as overall, limit_amount, is_auto from monthly_budgets order by is_auto;

\echo --- 3. student can update is_auto and limit on own budgets (expect UPDATE 1 twice):
update monthly_budgets set is_auto = true, limit_amount = 650 where category_id is null;
update monthly_budgets set is_auto = false where category_id is not null;

\echo --- 4. student can switch auto_budget off for themselves (expect UPDATE 1, then f):
update profiles set auto_budget = false where id = :'ali';
select auto_budget from profiles where id = :'ali';

\echo --- 5. student cannot change auto_budget of another student (expect UPDATE 0):
update profiles set auto_budget = false where id = :'siti';

\echo --- 6. column grant still blocks other profile columns (expect permission denied):
update profiles set email = 'x@y.z' where id = :'ali';

reset role;
\echo --- 7. Siti unchanged (expect t) and Ali budgets (expect overall 650 t, campus 180 f):
select auto_budget from profiles where id = :'siti';
select category_id is null as overall, limit_amount, is_auto from monthly_budgets order by overall desc;
