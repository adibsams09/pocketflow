\set ON_ERROR_STOP 0
-- signup with metadata + without metadata
insert into auth.users(id,email,raw_user_meta_data) values
 ('11111111-1111-1111-1111-111111111111','ali@siswa.upsi.edu.my','{"full_name":"Ali Ahmad","university":"Universiti Pendidikan Sultan Idris (UPSI)","programme":"Bachelor of Education (IT)","year_of_study":3,"current_semester":5,"main_financial_source":"ptptn"}'),
 ('22222222-2222-2222-2222-222222222222','siti@student.um.edu.my', null);
select id, full_name, university, year_of_study, main_financial_source from public.profiles order by email;

set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
\echo --- Ali sees profiles (expect 1):
select count(*) from profiles;
\echo --- Ali sees categories (expect 24):
select count(*) from categories;
\echo --- Ali adds expense (expect OK):
insert into transactions(type, category_id, amount, title) select 'expense', id, 12.50, 'Nasi lemak' from categories where key='campus_food';
\echo --- Ali expense with income category (expect ERROR type mismatch):
insert into transactions(type, category_id, amount, title) select 'expense', id, 5, 'bad' from categories where key='ptptn';
\echo --- Ali negative amount (expect ERROR check):
insert into transactions(type, category_id, amount, title) select 'expense', id, -5, 'bad' from categories where key='campus_food';
\echo --- Ali updates own profile (expect UPDATE 1):
update profiles set current_semester = 6;
\echo --- Ali tries to change email (expect ERROR permission):
update profiles set email='x@x.com';
\echo --- Ali tries to modify system category (expect UPDATE 0):
update categories set name='hacked' where key='groceries';
\echo --- Ali inserts a row claiming Siti owns it (expect ERROR RLS):
insert into transactions(user_id,type, category_id, amount, title) select '22222222-2222-2222-2222-222222222222','expense', id, 1, 'spoof' from categories where key='campus_food';
insert into savings_goals(name,target_amount) values ('New Laptop', 3000);
insert into categories(user_id,type,name) values ('11111111-1111-1111-1111-111111111111','expense','Gym');
insert into notifications(type,title,message,dedupe_key) values ('budget_80','t','m','budget_80:2026-11:overall');
\echo --- duplicate notification (expect ERROR unique):
insert into notifications(type,title,message,dedupe_key) values ('budget_80','t','m','budget_80:2026-11:overall');

set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
\echo --- Siti sees profiles (expect 1, her own):
select full_name from profiles;
\echo --- Siti sees transactions (expect 0):
select count(*) from transactions;
\echo --- Siti sees categories (expect 24, not Ali Gym):
select count(*) from categories;
\echo --- Siti uses Ali custom category (expect ERROR not belong):
insert into transactions(type, category_id, amount, title) select 'expense', id, 3, 'x' from categories c where false union all select 'expense', (select id from categories where name='Gym' limit 1), 3, 'x';
\echo --- Siti contributes to Ali goal (expect ERROR RLS):
reset role; select id as goal from savings_goals \gset
set role authenticated; set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
insert into savings_contributions(goal_id, amount) values (:'goal', 10);
\echo --- Siti deletes Ali data (expect DELETE 0):
delete from transactions; delete from savings_goals;
\echo --- Two active semesters (expect second ERROR):
insert into semester_plans(name,start_date,end_date,is_active) values ('S1','2026-10-01','2027-02-15',true);
insert into semester_plans(name,start_date,end_date,is_active) values ('S2','2027-03-01','2027-07-15',true);
\echo --- end before start (expect ERROR):
insert into semester_plans(name,start_date,end_date) values ('S3','2027-03-01','2027-02-01');

set role anon; reset request.jwt.claim.sub;
\echo --- anon reads (expect ERROR permission):
select count(*) from categories;
select count(*) from profiles;
