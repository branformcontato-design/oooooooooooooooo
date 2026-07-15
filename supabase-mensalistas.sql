-- GESTAO PRO / NEXOR - Modulo Mensalistas
-- Pode rodar no SQL Editor do Supabase. E seguro rodar mais de uma vez.

create table if not exists public.client_memberships (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  client_name text not null,
  whatsapp text,
  vehicle_label text,
  plan_name text not null default 'Plano Mensal',
  monthly_value numeric(12,2) not null default 0,
  due_date date not null default current_date,
  status text not null default 'Ativo',
  notes text,
  created_at timestamptz not null default now()
);

create index if not exists idx_client_memberships_company
  on public.client_memberships(company_id);

alter table public.client_memberships enable row level security;

drop policy if exists client_memberships_select on public.client_memberships;
create policy client_memberships_select
on public.client_memberships
for select
using (
  exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and (
        p.role = 'master_admin'
        or p.company_id = client_memberships.company_id
      )
  )
);

drop policy if exists client_memberships_insert on public.client_memberships;
create policy client_memberships_insert
on public.client_memberships
for insert
with check (
  exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and (
        p.role = 'master_admin'
        or p.company_id = client_memberships.company_id
      )
  )
);

drop policy if exists client_memberships_update on public.client_memberships;
create policy client_memberships_update
on public.client_memberships
for update
using (
  exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and (
        p.role = 'master_admin'
        or p.company_id = client_memberships.company_id
      )
  )
)
with check (
  exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and (
        p.role = 'master_admin'
        or p.company_id = client_memberships.company_id
      )
  )
);

drop policy if exists client_memberships_delete on public.client_memberships;
create policy client_memberships_delete
on public.client_memberships
for delete
using (
  exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and (
        p.role = 'master_admin'
        or p.company_id = client_memberships.company_id
      )
  )
);
