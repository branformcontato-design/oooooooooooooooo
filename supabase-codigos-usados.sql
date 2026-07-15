-- GESTAO PRO / NEXOR - CODIGOS SUPABASE USADOS
-- Projeto:
-- https://jmcqlznwqwlwytqqdyxi.supabase.co
--
-- IMPORTANTE:
-- Nunca coloque service_role key no frontend.
-- Use apenas publishable/anon key no app e mantenha RLS ativo.

-- 1) Conferir se o usuario existe no Supabase Auth, esta confirmado e tem senha
select
  id,
  email,
  email_confirmed_at,
  encrypted_password is not null as has_password,
  created_at
from auth.users
where email in (
  'branformcontato@gmail.com',
  'arthurluizwds@gmail.com'
);

-- 2) Transformar o usuario Arthur em Admin Master
insert into public.profiles (id, name, role, status, company_id)
select
  u.id,
  'Arthur Luiz',
  'master_admin',
  'active',
  null
from auth.users u
where u.email = 'arthurluizwds@gmail.com'
on conflict (id) do update
set
  name = excluded.name,
  role = excluded.role,
  status = excluded.status,
  company_id = null;

-- 3) Conferir o profile do Admin Master
select *
from public.profiles
where id = '9aa278a9-2768-40c0-a716-aed9c5846a44';

-- Resultado esperado:
-- role = master_admin
-- status = active
-- company_id = null

-- 4) Conferir todos os admins master cadastrados
select
  p.id,
  u.email,
  p.name,
  p.role,
  p.status,
  p.company_id
from public.profiles p
left join auth.users u on u.id = p.id
where p.role = 'master_admin';

-- 5) Conferir empresas cadastradas
select *
from public.companies
order by created_at desc;

-- 6) Conferir usuarios vinculados a empresas
select
  p.id,
  u.email,
  p.name,
  p.role,
  p.status,
  c.name as company_name,
  c.slug as company_slug
from public.profiles p
left join auth.users u on u.id = p.id
left join public.companies c on c.id = p.company_id
order by p.created_at desc;

-- 7) Exemplo para vincular um usuario de empresa depois de criar a empresa
-- Troque os dois UUIDs antes de rodar.
/*
insert into public.profiles (id, company_id, name, role, status)
values (
  'UID_DO_USUARIO_DO_AUTH',
  'ID_DA_EMPRESA',
  'Nome do Usuario',
  'admin',
  'active'
)
on conflict (id) do update
set
  company_id = excluded.company_id,
  name = excluded.name,
  role = excluded.role,
  status = excluded.status;
*/

-- 8) Conferir agendamentos publicos recebidos
select *
from public.booking_requests
order by created_at desc;

-- 9) Conferir agenda processada
select *
from public.appointments
order by created_at desc;

-- 10) Recriar bucket de arquivos da empresa, caso precise
insert into storage.buckets (id, name, public)
values ('company-assets', 'company-assets', true)
on conflict (id) do nothing;
