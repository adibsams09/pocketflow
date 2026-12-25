-- =====================================================================
-- PocketFlow — Migration 0011: the student's own profile photo
--
-- Run ONCE, after 0001–0010:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- Approved 25/12/2026. No data is deleted or changed. Adds:
--   profiles.photo_path   where the student's photo is, or null = none.
--   bucket profile-photos PRIVATE storage for the photos (PNG, max 2 MB).
--   3 policies            a student can only see, add and delete files in
--                         the folder named with their own user id.
--
-- An older, cancelled version may have left a column "avatar_path" and a
-- bucket "avatars". They are not used and not touched here.
-- =====================================================================

begin;

alter table public.profiles
  add column if not exists photo_path text;

-- The path must be inside the student's own folder: <user id>/<number>.png
alter table public.profiles
  drop constraint if exists profiles_photo_path_check;
alter table public.profiles
  add constraint profiles_photo_path_check check (
    photo_path is null or photo_path ~ ('^' || id::text || '/[0-9]+\.png$')
  );

-- Row Level Security on profiles still limits this to the student's own row.
grant update (photo_path) on public.profiles to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('profile-photos', 'profile-photos', false, 2097152, array['image/png'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "profile photos: owner can view" on storage.objects;
create policy "profile photos: owner can view"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "profile photos: owner can add" on storage.objects;
create policy "profile photos: owner can add"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "profile photos: owner can delete" on storage.objects;
create policy "profile photos: owner can delete"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'profile-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

commit;
