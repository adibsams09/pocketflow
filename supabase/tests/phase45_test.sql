-- Local test for migration 0004. NEVER run on the real Supabase project.
\set ON_ERROR_STOP 0
insert into auth.users(id,email) values ('11111111-1111-1111-1111-111111111111','ali@siswa.upsi.edu.my');
set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
\echo --- allowance without the column defaults to false; with auto_renew true (expect 2 rows f, t):
insert into allowance_periods(source, amount, received_date, next_allowance_date) values ('family_allowance', 800, '2026-10-01', '2026-11-01');
insert into allowance_periods(source, amount, received_date, next_allowance_date, auto_renew) values ('family_allowance', 800, '2026-11-01', '2026-12-01', true);
select received_date, auto_renew from allowance_periods order by received_date;
\echo --- owner can turn it off (expect UPDATE 1):
update allowance_periods set auto_renew = false where received_date = '2026-11-01';
\echo --- profile copy marker: own row only (expect UPDATE 1):
update profiles set last_budget_copy_month = '2026-11-01' where id = '11111111-1111-1111-1111-111111111111';
reset role;
select last_budget_copy_month from profiles;
