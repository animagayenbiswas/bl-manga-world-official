-- BL Manga World Official — Supabase starter schema
-- Run in Supabase SQL Editor. Never put service_role keys in browser code.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Creator',
  avatar_url text,
  bio text,
  created_at timestamptz not null default now()
);

create table if not exists public.creator_private_details (
  user_id uuid primary key references auth.users(id) on delete cascade,
  payout_upi_id text,
  payout_email text,
  consent_at timestamptz,
  updated_at timestamptz not null default now()
);

create table if not exists public.manga_series (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  synopsis text not null default '',
  genre text not null default 'Other',
  cover_url text,
  status text not null default 'draft' check (status in ('draft','pending_review','published','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.manga_chapters (
  id uuid primary key default gen_random_uuid(),
  series_id uuid not null references public.manga_series(id) on delete cascade,
  creator_id uuid not null references auth.users(id) on delete cascade,
  chapter_number numeric(8,2) not null,
  title text not null,
  page_urls jsonb not null default '[]'::jsonb,
  status text not null default 'draft' check (status in ('draft','pending_review','published','rejected')),
  created_at timestamptz not null default now(),
  unique(series_id, chapter_number)
);

create table if not exists public.payout_requests (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete cascade,
  amount_inr numeric(12,2) not null check (amount_inr > 0),
  status text not null default 'pending' check (status in ('pending','verified','paid','rejected')),
  admin_note text,
  requested_at timestamptz not null default now(),
  reviewed_at timestamptz,
  paid_at timestamptz
);

create or replace function public.is_platform_admin()
returns boolean language sql stable security definer
set search_path = '' as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'platform_role') = 'admin', false);
$$;

alter table public.profiles enable row level security;
alter table public.creator_private_details enable row level security;
alter table public.manga_series enable row level security;
alter table public.manga_chapters enable row level security;
alter table public.payout_requests enable row level security;

drop policy if exists "Profiles are publicly readable" on public.profiles;
create policy "Profiles are publicly readable" on public.profiles for select using (true);
drop policy if exists "Users manage own profile" on public.profiles;
create policy "Users manage own profile" on public.profiles for all to authenticated
using (auth.uid() = id or public.is_platform_admin())
with check (auth.uid() = id or public.is_platform_admin());

drop policy if exists "Owner and admin can view payout details" on public.creator_private_details;
create policy "Owner and admin can view payout details" on public.creator_private_details
for select to authenticated using (auth.uid() = user_id or public.is_platform_admin());
drop policy if exists "Owner can manage own payout details" on public.creator_private_details;
create policy "Owner can manage own payout details" on public.creator_private_details
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Owner can update own payout details" on public.creator_private_details;
create policy "Owner can update own payout details" on public.creator_private_details
for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "Published series are public" on public.manga_series;
create policy "Published series are public" on public.manga_series for select
using (status = 'published' or auth.uid() = creator_id or public.is_platform_admin());
drop policy if exists "Creators manage own series" on public.manga_series;
create policy "Creators manage own series" on public.manga_series for insert to authenticated
with check (auth.uid() = creator_id);
drop policy if exists "Creators update own series" on public.manga_series;
create policy "Creators update own series" on public.manga_series for update to authenticated
using (auth.uid() = creator_id or public.is_platform_admin())
with check (auth.uid() = creator_id or public.is_platform_admin());

drop policy if exists "Published chapters are public" on public.manga_chapters;
create policy "Published chapters are public" on public.manga_chapters for select
using (status = 'published' or auth.uid() = creator_id or public.is_platform_admin());
drop policy if exists "Creators add own chapters" on public.manga_chapters;
create policy "Creators add own chapters" on public.manga_chapters for insert to authenticated
with check (auth.uid() = creator_id);
drop policy if exists "Creators update own chapters" on public.manga_chapters;
create policy "Creators update own chapters" on public.manga_chapters for update to authenticated
using (auth.uid() = creator_id or public.is_platform_admin())
with check (auth.uid() = creator_id or public.is_platform_admin());

drop policy if exists "Creators and admins view payout requests" on public.payout_requests;
create policy "Creators and admins view payout requests" on public.payout_requests for select to authenticated
using (auth.uid() = creator_id or public.is_platform_admin());
drop policy if exists "Creators create own payout requests" on public.payout_requests;
create policy "Creators create own payout requests" on public.payout_requests for insert to authenticated
with check (auth.uid() = creator_id and status = 'pending');
drop policy if exists "Admins update payout requests" on public.payout_requests;
create policy "Admins update payout requests" on public.payout_requests for update to authenticated
using (public.is_platform_admin()) with check (public.is_platform_admin());

create index if not exists manga_series_status_idx on public.manga_series(status);
create index if not exists manga_chapters_series_idx on public.manga_chapters(series_id);
create index if not exists payout_requests_creator_idx on public.payout_requests(creator_id, requested_at desc);

-- IMPORTANT:
-- Set platform_role=admin only in trusted Supabase Auth app_metadata using a secure server-side process.
-- Never allow users to edit app_metadata from the client.
-- Configure a private storage bucket for manga pages and cover images with owner-scoped storage policies.
-- This schema stores payout details privately; actual transfers must be reviewed and made separately.
