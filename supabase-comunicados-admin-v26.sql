-- Gestao Pro Nexor - Comunicados Admin v26
-- Cole no SQL Editor do Supabase. Seguro para rodar mais de uma vez.

create extension if not exists pgcrypto;

create table if not exists public.admin_messages (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  title text not null,
  body text not null,
  category text default 'Aviso',
  priority text default 'normal',
  status text default 'sent',
  read_at timestamptz,
  created_by uuid,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create index if not exists idx_admin_messages_company_created
  on public.admin_messages(company_id, created_at desc);

create index if not exists idx_admin_messages_company_unread
  on public.admin_messages(company_id, read_at)
  where read_at is null;

alter table public.admin_messages enable row level security;

drop policy if exists "admin_messages_master_all" on public.admin_messages;
create policy "admin_messages_master_all" on public.admin_messages
for all
using (exists (
  select 1 from public.profiles
  where profiles.id = auth.uid()
    and profiles.role = 'master_admin'
))
with check (exists (
  select 1 from public.profiles
  where profiles.id = auth.uid()
    and profiles.role = 'master_admin'
));

drop policy if exists "admin_messages_company_read_update" on public.admin_messages;
create policy "admin_messages_company_read_update" on public.admin_messages
for select
using (company_id in (
  select profiles.company_id from public.profiles
  where profiles.id = auth.uid()
));

drop policy if exists "admin_messages_company_mark_read" on public.admin_messages;
create policy "admin_messages_company_mark_read" on public.admin_messages
for update
using (company_id in (
  select profiles.company_id from public.profiles
  where profiles.id = auth.uid()
))
with check (company_id in (
  select profiles.company_id from public.profiles
  where profiles.id = auth.uid()
));
