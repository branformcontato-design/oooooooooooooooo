-- GESTAO PRO / NEXOR - CONFIGURACAO COMPLETA DO SUPABASE
-- Rode este arquivo no SQL Editor do projeto:
-- https://jmcqlznwqwlwytqqdyxi.supabase.co

create extension if not exists pgcrypto;

create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text unique not null,
  plan text default 'Pro',
  plan_price numeric default 149,
  payment_due_date date,
  payment_status text default 'paid',
  last_payment_at timestamptz,
  status text default 'active',
  whatsapp text,
  logo_url text,
  created_at timestamptz default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  company_id uuid references public.companies(id) on delete set null,
  name text,
  email text,
  role text default 'admin',
  status text default 'active',
  created_at timestamptz default now()
);

create table if not exists public.clients (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  name text,
  whatsapp text,
  email text,
  document text,
  address text,
  birth_date date,
  notes text,
  last_visit date,
  created_at timestamptz default now()
);

create table if not exists public.vehicles (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  client_name text,
  plate text,
  brand text,
  model text,
  year text,
  color text,
  km text,
  notes text,
  created_at timestamptz default now()
);

create table if not exists public.services (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  name text,
  price numeric default 0,
  duration text,
  description text,
  cost numeric default 0,
  created_at timestamptz default now()
);

create table if not exists public.budgets (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  items jsonb default '[]'::jsonb,
  total numeric default 0,
  status text default 'Aguardando',
  notes text,
  created_at timestamptz default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  client_name text,
  vehicle text,
  services text,
  products text,
  total numeric default 0,
  status text default 'Agendado',
  notes text,
  created_at timestamptz default now()
);

create table if not exists public.appointments (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  client_name text,
  service_name text,
  date date,
  time text,
  vehicle text,
  whatsapp text,
  notes text,
  source text default 'manual',
  status text default 'scheduled',
  created_at timestamptz default now()
);

create table if not exists public.finance_entries (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  type text,
  description text,
  amount numeric default 0,
  date date,
  created_at timestamptz default now()
);

create table if not exists public.stock_items (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  product text,
  supplier text,
  quantity numeric default 0,
  min_quantity numeric default 0,
  cost numeric default 0,
  created_at timestamptz default now()
);

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  name text,
  role text,
  phone text,
  email text,
  permission text,
  productivity numeric default 0,
  created_at timestamptz default now()
);

create table if not exists public.booking_requests (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references public.companies(id) on delete cascade,
  name text,
  whatsapp text,
  plate text,
  brand text,
  model text,
  color text,
  service_name text,
  date date,
  time text,
  notes text,
  status text default 'confirmed',
  created_at timestamptz default now()
);

alter table public.companies add column if not exists whatsapp text;
alter table public.companies add column if not exists logo_url text;
alter table public.companies add column if not exists plan_price numeric default 149;
alter table public.companies add column if not exists payment_due_date date;
alter table public.companies add column if not exists payment_status text default 'paid';
alter table public.companies add column if not exists last_payment_at timestamptz;
alter table public.profiles add column if not exists email text;
alter table public.clients add column if not exists document text;
alter table public.clients add column if not exists address text;
alter table public.clients add column if not exists birth_date date;
alter table public.clients add column if not exists notes text;
alter table public.clients add column if not exists last_visit date;
alter table public.vehicles add column if not exists client_name text;
alter table public.vehicles add column if not exists year text;
alter table public.vehicles add column if not exists km text;
alter table public.vehicles add column if not exists notes text;
alter table public.services add column if not exists duration text;
alter table public.services add column if not exists description text;
alter table public.services add column if not exists cost numeric default 0;
alter table public.orders add column if not exists client_name text;
alter table public.orders add column if not exists vehicle text;
alter table public.orders add column if not exists services text;
alter table public.orders add column if not exists products text;
alter table public.orders add column if not exists total numeric default 0;
alter table public.orders add column if not exists notes text;
alter table public.appointments add column if not exists client_name text;
alter table public.appointments add column if not exists service_name text;
alter table public.appointments add column if not exists vehicle text;
alter table public.appointments add column if not exists whatsapp text;
alter table public.appointments add column if not exists notes text;
alter table public.appointments add column if not exists source text default 'manual';
alter table public.finance_entries add column if not exists description text;
alter table public.finance_entries add column if not exists amount numeric default 0;
alter table public.stock_items add column if not exists product text;
alter table public.stock_items add column if not exists supplier text;
alter table public.stock_items add column if not exists quantity numeric default 0;
alter table public.stock_items add column if not exists min_quantity numeric default 0;
alter table public.stock_items add column if not exists cost numeric default 0;
alter table public.employees add column if not exists phone text;
alter table public.employees add column if not exists permission text;
alter table public.employees add column if not exists productivity numeric default 0;
alter table public.booking_requests add column if not exists status text default 'confirmed';

create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid() and status = 'active';
$$;

create or replace function public.current_company_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select company_id from public.profiles where id = auth.uid() and status = 'active';
$$;

create or replace function public.is_master_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'master_admin'
      and status = 'active'
  );
$$;

create or replace function public.company_accepts_booking(target_company uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.companies
    where id = target_company
      and status = 'active'
  );
$$;

grant execute on function public.company_accepts_booking(uuid) to anon, authenticated;

create or replace function public.process_booking_request()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if exists (
    select 1
    from public.appointments
    where company_id = new.company_id
      and date = new.date
      and time = new.time
      and coalesce(status, 'scheduled') <> 'cancelled'
  ) then
    raise exception 'HORARIO_OCUPADO';
  end if;

  insert into public.clients (company_id, name, whatsapp, notes, last_visit)
  values (new.company_id, new.name, new.whatsapp, new.notes, new.date);

  insert into public.vehicles (company_id, client_name, plate, brand, model, color, notes)
  values (new.company_id, new.name, new.plate, new.brand, new.model, new.color, 'Criado pelo agendamento online');

  insert into public.appointments (company_id, client_name, service_name, date, time, vehicle, whatsapp, notes, source, status)
  values (
    new.company_id,
    new.name,
    new.service_name,
    new.date,
    new.time,
    trim(coalesce(new.brand, '') || ' ' || coalesce(new.model, '')),
    new.whatsapp,
    new.notes,
    'online',
    'scheduled'
  );

  new.status := 'confirmed';
  return new;
end;
$$;

drop trigger if exists trg_process_booking_request on public.booking_requests;
create trigger trg_process_booking_request
before insert on public.booking_requests
for each row execute function public.process_booking_request();

create or replace function public.create_public_booking(
  p_company_id uuid,
  p_name text,
  p_whatsapp text,
  p_plate text,
  p_brand text,
  p_model text,
  p_color text,
  p_service_name text,
  p_date date,
  p_time text,
  p_notes text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  appointment_id uuid;
begin
  if not public.company_accepts_booking(p_company_id) then
    raise exception 'EMPRESA_INDISPONIVEL';
  end if;

  if exists (
    select 1
    from public.appointments
    where company_id = p_company_id
      and date = p_date
      and time = p_time
      and coalesce(status, 'scheduled') <> 'cancelled'
  ) then
    raise exception 'HORARIO_OCUPADO';
  end if;

  insert into public.clients (company_id, name, whatsapp, notes, last_visit)
  values (p_company_id, p_name, p_whatsapp, p_notes, p_date);

  insert into public.vehicles (company_id, client_name, plate, brand, model, color, notes)
  values (p_company_id, p_name, p_plate, p_brand, p_model, p_color, 'Criado pelo agendamento online');

  insert into public.appointments (company_id, client_name, service_name, date, time, vehicle, whatsapp, notes, source, status)
  values (
    p_company_id,
    p_name,
    p_service_name,
    p_date,
    p_time,
    trim(coalesce(p_brand, '') || ' ' || coalesce(p_model, '')),
    p_whatsapp,
    p_notes,
    'online',
    'scheduled'
  )
  returning id into appointment_id;

  return appointment_id;
end;
$$;

grant execute on function public.create_public_booking(uuid,text,text,text,text,text,text,text,date,text,text) to anon, authenticated;

alter table public.companies enable row level security;
alter table public.profiles enable row level security;
alter table public.clients enable row level security;
alter table public.vehicles enable row level security;
alter table public.services enable row level security;
alter table public.budgets enable row level security;
alter table public.orders enable row level security;
alter table public.appointments enable row level security;
alter table public.finance_entries enable row level security;
alter table public.stock_items enable row level security;
alter table public.employees enable row level security;
alter table public.booking_requests enable row level security;

drop policy if exists companies_select on public.companies;
create policy companies_select on public.companies
for select to authenticated
using (public.is_master_admin() or id = public.current_company_id());

drop policy if exists companies_insert on public.companies;
create policy companies_insert on public.companies
for insert to authenticated
with check (public.is_master_admin());

drop policy if exists companies_update on public.companies;
create policy companies_update on public.companies
for update to authenticated
using (public.is_master_admin() or id = public.current_company_id())
with check (public.is_master_admin() or id = public.current_company_id());

drop policy if exists companies_delete on public.companies;
create policy companies_delete on public.companies
for delete to authenticated
using (public.is_master_admin());

drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles
for select to authenticated
using (id = auth.uid() or public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists profiles_upsert on public.profiles;
create policy profiles_upsert on public.profiles
for all to authenticated
using (public.is_master_admin() or id = auth.uid())
with check (public.is_master_admin() or id = auth.uid());

drop policy if exists tenant_select_clients on public.clients;
drop policy if exists tenant_write_clients on public.clients;
create policy tenant_select_clients on public.clients for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_clients on public.clients for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists tenant_select_vehicles on public.vehicles;
drop policy if exists tenant_write_vehicles on public.vehicles;
create policy tenant_select_vehicles on public.vehicles for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_vehicles on public.vehicles for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists tenant_select_services on public.services;
drop policy if exists tenant_write_services on public.services;
create policy tenant_select_services on public.services for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_services on public.services for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists tenant_select_budgets on public.budgets;
drop policy if exists tenant_write_budgets on public.budgets;
create policy tenant_select_budgets on public.budgets for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_budgets on public.budgets for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists tenant_select_orders on public.orders;
drop policy if exists tenant_write_orders on public.orders;
create policy tenant_select_orders on public.orders for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_orders on public.orders for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists tenant_select_appointments on public.appointments;
drop policy if exists tenant_write_appointments on public.appointments;
create policy tenant_select_appointments on public.appointments for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_appointments on public.appointments for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists tenant_select_finance_entries on public.finance_entries;
drop policy if exists tenant_write_finance_entries on public.finance_entries;
create policy tenant_select_finance_entries on public.finance_entries for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_finance_entries on public.finance_entries for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists tenant_select_stock_items on public.stock_items;
drop policy if exists tenant_write_stock_items on public.stock_items;
create policy tenant_select_stock_items on public.stock_items for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_stock_items on public.stock_items for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists tenant_select_employees on public.employees;
drop policy if exists tenant_write_employees on public.employees;
create policy tenant_select_employees on public.employees for select to authenticated using (public.is_master_admin() or company_id = public.current_company_id());
create policy tenant_write_employees on public.employees for all to authenticated using (public.is_master_admin() or company_id = public.current_company_id()) with check (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists booking_requests_select on public.booking_requests;
create policy booking_requests_select on public.booking_requests
for select to authenticated
using (public.is_master_admin() or company_id = public.current_company_id());

drop policy if exists booking_requests_public_insert on public.booking_requests;
create policy booking_requests_public_insert on public.booking_requests
for insert to anon, authenticated
with check (public.company_accepts_booking(company_id));

drop policy if exists booking_requests_update on public.booking_requests;
create policy booking_requests_update on public.booking_requests
for update to authenticated
using (public.is_master_admin() or company_id = public.current_company_id())
with check (public.is_master_admin() or company_id = public.current_company_id());

insert into storage.buckets (id, name, public)
values ('company-assets', 'company-assets', true)
on conflict (id) do update set public = true;

drop policy if exists company_assets_public_read on storage.objects;
create policy company_assets_public_read on storage.objects
for select to anon, authenticated
using (bucket_id = 'company-assets');

drop policy if exists company_assets_authenticated_insert on storage.objects;
create policy company_assets_authenticated_insert on storage.objects
for insert to authenticated
with check (bucket_id = 'company-assets');

drop policy if exists company_assets_authenticated_update on storage.objects;
create policy company_assets_authenticated_update on storage.objects
for update to authenticated
using (bucket_id = 'company-assets')
with check (bucket_id = 'company-assets');

drop policy if exists company_assets_authenticated_delete on storage.objects;
create policy company_assets_authenticated_delete on storage.objects
for delete to authenticated
using (bucket_id = 'company-assets');

insert into public.profiles (id, name, email, role, status, company_id)
select
  u.id,
  'Arthur Luiz',
  u.email,
  'master_admin',
  'active',
  null
from auth.users u
where u.email = 'arthurluizwds@gmail.com'
on conflict (id) do update
set
  name = excluded.name,
  email = excluded.email,
  role = excluded.role,
  status = excluded.status,
  company_id = null;

notify pgrst, 'reload schema';

select
  'OK - Gestao Pro configurado' as status,
  p.id,
  u.email,
  p.role,
  p.status
from public.profiles p
left join auth.users u on u.id = p.id
where u.email = 'arthurluizwds@gmail.com';
