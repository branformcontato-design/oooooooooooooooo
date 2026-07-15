create table if not exists public.client_memberships (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  client_name text not null,
  whatsapp text,
  vehicle_label text,
  plan_name text not null default 'Mensal',
  monthly_value numeric default 0,
  due_date date,
  status text default 'Ativo',
  notes text,
  created_at timestamptz default now()
);

alter table public.client_memberships enable row level security;

drop policy if exists tenant_select_client_memberships on public.client_memberships;
drop policy if exists tenant_write_client_memberships on public.client_memberships;

create policy tenant_select_client_memberships
on public.client_memberships
for select
to authenticated
using (public.is_master_admin() or company_id = public.current_company_id());

create policy tenant_write_client_memberships
on public.client_memberships
for all
to authenticated
using (public.is_master_admin() or company_id = public.current_company_id())
with check (public.is_master_admin() or company_id = public.current_company_id());

notify pgrst, 'reload schema';
