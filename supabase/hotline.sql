
-- 1) UUID generator (Supabase usually has this, but safe to ensure)
create extension if not exists pgcrypto;

-- 2) Category enum (matches your UI categories)
do $$
begin
  if not exists (select 1 from pg_type where typname = 'hotline_category') then
    create type public.hotline_category as enum (
      'emergency',
      'local',
      'police',
      'fire',
      'medical',
      'weather',
      'social',
      'other'
    );
  end if;
end $$;

-- 3) Admin allow-list (so only admins can update; everyone can read)
create table if not exists public.app_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

-- 4) Hotline agencies (one row per “label” in your UI)
create table if not exists public.hotline_agencies (
  id uuid primary key default gen_random_uuid(),
  label text not null,
  description text null,
  category public.hotline_category not null default 'other',
  sort_order int not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint hotline_agencies_label_unique unique (label)
);

-- 5) Hotline numbers (one row per phone number)
create table if not exists public.hotline_numbers (
  id uuid primary key default gen_random_uuid(),
  agency_id uuid not null references public.hotline_agencies(id) on delete cascade,
  phone_raw text not null,          -- store exactly what you want to display (e.g., 0917-772-5016)
  phone_e164 text null,             -- optional: +639177725016 (if you later want normalization)
  sort_order int not null default 0,
  is_primary boolean not null default false,
  notes text null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint hotline_numbers_unique_per_agency unique (agency_id, phone_raw)
);

create index if not exists idx_hotline_numbers_agency_id on public.hotline_numbers(agency_id);
create index if not exists idx_hotline_agencies_category on public.hotline_agencies(category);

-- 6) updated_at triggers
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end $$;

drop trigger if exists trg_hotline_agencies_updated_at on public.hotline_agencies;
create trigger trg_hotline_agencies_updated_at
before update on public.hotline_agencies
for each row execute function public.set_updated_at();

drop trigger if exists trg_hotline_numbers_updated_at on public.hotline_numbers;
create trigger trg_hotline_numbers_updated_at
before update on public.hotline_numbers
for each row execute function public.set_updated_at();

-- 7) RLS policies
alter table public.hotline_agencies enable row level security;
alter table public.hotline_numbers enable row level security;
alter table public.app_admins enable row level security;

-- Public read access (anon + authenticated) for hotlines
drop policy if exists "hotline_agencies_read" on public.hotline_agencies;
create policy "hotline_agencies_read"
on public.hotline_agencies
for select
using (true);

drop policy if exists "hotline_numbers_read" on public.hotline_numbers;
create policy "hotline_numbers_read"
on public.hotline_numbers
for select
using (true);

-- Only admins can write
drop policy if exists "hotline_agencies_admin_write" on public.hotline_agencies;
create policy "hotline_agencies_admin_write"
on public.hotline_agencies
for insert, update, delete
using (exists (select 1 from public.app_admins a where a.user_id = auth.uid()))
with check (exists (select 1 from public.app_admins a where a.user_id = auth.uid()));

drop policy if exists "hotline_numbers_admin_write" on public.hotline_numbers;
create policy "hotline_numbers_admin_write"
on public.hotline_numbers
for insert, update, delete
using (exists (select 1 from public.app_admins a where a.user_id = auth.uid()))
with check (exists (select 1 from public.app_admins a where a.user_id = auth.uid()));

-- app_admins table locked down (only service role / SQL editor should manage it)
drop policy if exists "app_admins_no_public_read" on public.app_admins;
create policy "app_admins_no_public_read"
on public.app_admins
for select
using (false);