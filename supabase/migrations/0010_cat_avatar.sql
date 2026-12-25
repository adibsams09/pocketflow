-- =====================================================================
-- PocketFlow — Migration 0010: cat avatar on the profile
--
-- Run ONCE, after 0001–0009:
--   Supabase Dashboard -> SQL Editor -> New query -> paste the CONTENT
--   of this file (not its name) -> Run
--
-- Adds one column (approved 24/12/2026). No data is deleted or changed.
--   profiles.avatar_key  the cat the student picked, or null = initials.
-- The pictures are drawn inside the app; nothing is uploaded or stored
-- except this short key.
-- =====================================================================

begin;

alter table public.profiles
  add column if not exists avatar_key text;

alter table public.profiles
  drop constraint if exists profiles_avatar_key_check;

alter table public.profiles
  add constraint profiles_avatar_key_check check (
    avatar_key is null or avatar_key in (
      'calico', 'siamese', 'tabby', 'oyen', 'british_shorthair', 'maine_coon'
    )
  );

-- Students may change their own avatar only (Row Level Security on
-- profiles still applies).
grant update (avatar_key) on public.profiles to authenticated;

commit;
