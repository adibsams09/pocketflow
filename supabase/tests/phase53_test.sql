-- Local test for migration 0008. NEVER run on the real Supabase project.
\set ON_ERROR_STOP 0
\set ali '11111111-1111-1111-1111-111111111111'
\set siti '22222222-2222-2222-2222-222222222222'
insert into auth.users(id,email) values (:'ali','ali@siswa.upsi.edu.my'), (:'siti','siti@siswa.upsi.edu.my');

set role authenticated;
set request.jwt.claim.sub = :'ali';
\echo --- 1. plan without bills: all four default to 0:
insert into semester_plans(name, start_date, end_date, tuition_fees, accommodation_fees)
  values ('Sem 7', '2026-12-03', '2027-04-03', 1350, 550);
select internet_monthly, utilities_monthly, phone_monthly, other_monthly from semester_plans;

\echo --- 2. student saves monthly bills (expect UPDATE 1):
update semester_plans set internet_monthly = 50, utilities_monthly = 80, phone_monthly = 35, other_monthly = 20;
select internet_monthly, utilities_monthly, phone_monthly, other_monthly from semester_plans;

\echo --- 3. negative bill rejected (expect check constraint ERROR):
update semester_plans set phone_monthly = -1;

\echo --- 4. Siti cannot see or change Ali plan (expect 0 rows, UPDATE 0):
set request.jwt.claim.sub = :'siti';
select count(*) from semester_plans;
update semester_plans set internet_monthly = 999;

reset role;
\echo --- 5. Ali values unchanged (expect 50, 80, 35, 20):
select internet_monthly, utilities_monthly, phone_monthly, other_monthly from semester_plans;
