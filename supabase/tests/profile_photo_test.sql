-- Local test for migration 0011. NEVER run on the real Supabase project.
-- Run after local_auth_stub.sql and 0001-0010, then this file, which adds a
-- small stand-in for Supabase Storage before running 0011 itself.
\set ON_ERROR_STOP 0
create schema storage;
create table storage.buckets (id text primary key, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects (id uuid primary key default gen_random_uuid(), bucket_id text references storage.buckets(id), name text);
alter table storage.objects enable row level security;
create function storage.foldername(name text) returns text[] language sql immutable as
  $$ select (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'), 1) - 1] $$;
grant usage on schema storage to authenticated, anon;
grant select, insert, update, delete on storage.objects to authenticated, anon;
\i supabase/migrations/0011_profile_photo.sql

insert into auth.users(id,email) values
 ('11111111-1111-1111-1111-111111111111','ali@siswa.upsi.edu.my'),
 ('22222222-2222-2222-2222-222222222222','siti@student.um.edu.my');
\echo --- bucket is private (expect f):
select public from storage.buckets where id = 'profile-photos';

set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
\echo --- Ali adds his photo and links it (expect INSERT 0 1, UPDATE 1):
insert into storage.objects(bucket_id, name) values ('profile-photos', '11111111-1111-1111-1111-111111111111/1.png');
update profiles set photo_path = '11111111-1111-1111-1111-111111111111/1.png' where id = '11111111-1111-1111-1111-111111111111';
\echo --- Ali adds a file in Siti's folder (expect ERROR row-level security):
insert into storage.objects(bucket_id, name) values ('profile-photos', '22222222-2222-2222-2222-222222222222/1.png');
\echo --- Ali links Siti's photo (expect ERROR check):
update profiles set photo_path = '22222222-2222-2222-2222-222222222222/1.png' where id = '11111111-1111-1111-1111-111111111111';

set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
\echo --- Siti sees and deletes Ali's photo (expect 0, DELETE 0):
select count(*) from storage.objects;
delete from storage.objects;

set request.jwt.claim.sub = '';
set role anon;
\echo --- not signed in (expect 0):
select count(*) from storage.objects;

set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
\echo --- Ali deletes his own photo (expect DELETE 1):
delete from storage.objects;
reset role;
