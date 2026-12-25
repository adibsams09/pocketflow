-- Local test for migration 0007. NEVER run on the real Supabase project.
\set ON_ERROR_STOP 0
\set ali '11111111-1111-1111-1111-111111111111'
\set siti '22222222-2222-2222-2222-222222222222'
insert into auth.users(id,email) values (:'ali','ali@siswa.upsi.edu.my'), (:'siti','siti@siswa.upsi.edu.my');

\echo --- 1. new profile: target is NULL (follow suggestion):
select monthly_savings_target is null as follows_suggestion from profiles where id = :'ali';

set role authenticated;
set request.jwt.claim.sub = :'ali';
\echo --- 2. Ali sets RM50 (expect UPDATE 1), then back to NULL (expect UPDATE 1):
update profiles set monthly_savings_target = 50 where id = :'ali';
select monthly_savings_target from profiles where id = :'ali';
update profiles set monthly_savings_target = null where id = :'ali';
update profiles set monthly_savings_target = 50 where id = :'ali';

\echo --- 3. negative amount is rejected (expect check constraint ERROR):
update profiles set monthly_savings_target = -10 where id = :'ali';

\echo --- 4. Ali cannot change Siti (expect UPDATE 0):
update profiles set monthly_savings_target = 999 where id = :'siti';

reset role;
\echo --- 5. final values (expect Ali 50.00, Siti NULL):
select email, monthly_savings_target from profiles order by email;
