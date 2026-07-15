-- Gestao Pro Nexor - Modulos Premium v25
-- Cole no SQL Editor do Supabase. Seguro para rodar mais de uma vez.

create extension if not exists pgcrypto;

create table if not exists public.leads (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  name text not null,
  phone text,
  email text,
  service text,
  source text,
  estimated_value numeric default 0,
  stage text default 'Novo lead',
  notes text,
  next_action text,
  next_action_date date,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists public.quality_checks (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  order_id uuid,
  order_label text,
  status text default 'Aprovado',
  items jsonb default '[]'::jsonb,
  notes text,
  responsible text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists public.automations (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  name text not null,
  type text,
  message text,
  active boolean default true,
  trigger_rule text,
  allowed_time_start time default '08:00',
  allowed_time_end time default '20:00',
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  user_id uuid,
  action text not null,
  entity text,
  entity_id text,
  metadata jsonb default '{}'::jsonb,
  created_at timestamptz default now()
);

create index if not exists idx_leads_company_stage on public.leads(company_id, stage);
create index if not exists idx_quality_company_status on public.quality_checks(company_id, status);
create index if not exists idx_automations_company_active on public.automations(company_id, active);
create index if not exists idx_audit_company_created on public.audit_logs(company_id, created_at desc);

alter table public.leads enable row level security;
alter table public.quality_checks enable row level security;
alter table public.automations enable row level security;
alter table public.audit_logs enable row level security;

drop policy if exists "leads_company_access" on public.leads;
create policy "leads_company_access" on public.leads for all
using (company_id in (select company_id from public.profiles where id = auth.uid()) or exists (select 1 from public.profiles where id = auth.uid() and role = 'master_admin'))
with check (company_id in (select company_id from public.profiles where id = auth.uid()) or exists (select 1 from public.profiles where id = auth.uid() and role = 'master_admin'));

drop policy if exists "quality_checks_company_access" on public.quality_checks;
create policy "quality_checks_company_access" on public.quality_checks for all
using (company_id in (select company_id from public.profiles where id = auth.uid()) or exists (select 1 from public.profiles where id = auth.uid() and role = 'master_admin'))
with check (company_id in (select company_id from public.profiles where id = auth.uid()) or exists (select 1 from public.profiles where id = auth.uid() and role = 'master_admin'));

drop policy if exists "automations_company_access" on public.automations;
create policy "automations_company_access" on public.automations for all
using (company_id in (select company_id from public.profiles where id = auth.uid()) or exists (select 1 from public.profiles where id = auth.uid() and role = 'master_admin'))
with check (company_id in (select company_id from public.profiles where id = auth.uid()) or exists (select 1 from public.profiles where id = auth.uid() and role = 'master_admin'));

drop policy if exists "audit_logs_company_access" on public.audit_logs;
create policy "audit_logs_company_access" on public.audit_logs for all
using (company_id in (select company_id from public.profiles where id = auth.uid()) or exists (select 1 from public.profiles where id = auth.uid() and role = 'master_admin'))
with check (company_id in (select company_id from public.profiles where id = auth.uid()) or exists (select 1 from public.profiles where id = auth.uid() and role = 'master_admin'));
