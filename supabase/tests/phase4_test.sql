-- Local test for migration 0003. NEVER run on the real Supabase project.
\set ON_ERROR_STOP 0
insert into auth.users(id,email,raw_user_meta_data) values
 ('11111111-1111-1111-1111-111111111111','ali@siswa.upsi.edu.my','{"full_name":"Ali Ahmad"}'),
 ('22222222-2222-2222-2222-222222222222','siti@student.um.edu.my', null);
\echo --- defaults for a new profile (expect t, t, 21:00:00):
select notifications_enabled, daily_reminder_enabled, daily_reminder_time from profiles where email like 'ali%';
\echo --- utilities category exists, essential (expect 1 row):
select key, name, is_essential from categories where key = 'utilities';

set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
\echo --- Ali changes his settings (expect UPDATE 1):
update profiles set notifications_enabled = false, daily_reminder_time = '20:30' where id = '11111111-1111-1111-1111-111111111111';
\echo --- Ali changes Siti settings (expect UPDATE 0):
update profiles set notifications_enabled = false where id = '22222222-2222-2222-2222-222222222222';
\echo --- Ali still cannot change his email (expect ERROR permission):
update profiles set email = 'x@x.com';
\echo --- Shared expense saved, my share recorded once (expect INSERT, INSERT, then ERROR duplicate):
insert into shared_expenses(description, expense_type, total_amount, participants, share_amount)
  values ('Electric bill Nov', 'electricity', 100, 3, 33.33) returning id as sid \gset
insert into transactions(type, category_id, amount, title, source, shared_expense_id)
  select 'expense', id, 33.33, 'Electric bill Nov (my share)', 'shared_expense', :'sid' from categories where key = 'utilities';
insert into transactions(type, category_id, amount, title, source, shared_expense_id)
  select 'expense', id, 33.33, 'again', 'shared_expense', :'sid' from categories where key = 'utilities';
\echo --- participants < 2 (expect ERROR check):
insert into shared_expenses(description, expense_type, total_amount, participants, share_amount)
  values ('x', 'other', 10, 1, 10);
\echo --- reverse embed: shared expense with its transaction (expect 1):
select count(*) from shared_expenses s join transactions t on t.shared_expense_id = s.id;

reset role;
\echo --- final settings (expect Ali f 20:30, Siti t 21:00):
select email, notifications_enabled, daily_reminder_time from profiles order by email;
