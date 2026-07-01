create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  invite_code text not null unique,
  protein_target integer not null default 90,
  is_admin boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.protein_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  log_date date not null default current_date,
  name text not null,
  portion text not null,
  protein integer not null check (protein >= 0),
  icon text not null default 'egg',
  created_at timestamptz not null default now()
);

create table if not exists public.friendships (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  friend_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (owner_id, friend_id),
  check (owner_id <> friend_id)
);

create table if not exists public.app_settings (
  id integer primary key default 1 check (id = 1),
  default_target integer not null default 90,
  start_protein integer not null default 0,
  alert_threshold integer not null default 20,
  accent text not null default '#4d9f80',
  saved_note text not null default '提醒逻辑先保存，不打扰。只有家人明显低于目标，并且已经接近晚饭后，才建议发提醒；平时以主动查看为主。',
  foods jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);

insert into public.app_settings (id, foods)
values (
  1,
  '[
    {"name":"鸡蛋","portion":"熟鸡蛋 1 个约 50g","protein":6,"icon":"egg"},
    {"name":"牛奶","portion":"即饮 1 杯 250ml","protein":8,"icon":"milk"},
    {"name":"五花肉","portion":"熟重 200g","protein":28,"icon":"pork"},
    {"name":"虾","portion":"熟虾 1 只约 20g","protein":5,"icon":"shrimp"},
    {"name":"鱼","portion":"熟鱼肉 200g","protein":40,"icon":"fish"},
    {"name":"牛排","portion":"熟重 150g","protein":39,"icon":"steak"},
    {"name":"豆腐","portion":"熟豆腐 200g","protein":16,"icon":"tofu"},
    {"name":"豆浆","portion":"即饮 1 杯 300ml","protein":9,"icon":"soy"},
    {"name":"鸡胸肉","portion":"熟重 100g","protein":31,"icon":"chicken"}
  ]'::jsonb
)
on conflict (id) do nothing;

create or replace function public.find_profile_by_invite(code text)
returns table (
  id uuid,
  name text,
  invite_code text,
  protein_target integer
)
language sql
security definer
set search_path = public
as $$
  select p.id, p.name, p.invite_code, p.protein_target
  from public.profiles p
  where p.invite_code = code
  limit 1;
$$;

grant execute on function public.find_profile_by_invite(text) to authenticated;

alter table public.profiles enable row level security;
alter table public.protein_logs enable row level security;
alter table public.friendships enable row level security;
alter table public.app_settings enable row level security;

drop policy if exists "profiles_select_self_or_friend" on public.profiles;
create policy "profiles_select_self_or_friend"
on public.profiles for select
using (
  id = auth.uid()
  or exists (
    select 1 from public.friendships f
    where f.owner_id = auth.uid() and f.friend_id = profiles.id
  )
);

drop policy if exists "profiles_insert_self" on public.profiles;
create policy "profiles_insert_self"
on public.profiles for insert
with check (id = auth.uid());

drop policy if exists "profiles_update_self" on public.profiles;
create policy "profiles_update_self"
on public.profiles for update
using (id = auth.uid())
with check (id = auth.uid());

drop policy if exists "logs_select_self_or_friend" on public.protein_logs;
create policy "logs_select_self_or_friend"
on public.protein_logs for select
using (
  user_id = auth.uid()
  or exists (
    select 1 from public.friendships f
    where f.owner_id = auth.uid() and f.friend_id = protein_logs.user_id
  )
);

drop policy if exists "logs_insert_self" on public.protein_logs;
create policy "logs_insert_self"
on public.protein_logs for insert
with check (user_id = auth.uid());

drop policy if exists "logs_delete_self" on public.protein_logs;
create policy "logs_delete_self"
on public.protein_logs for delete
using (user_id = auth.uid());

drop policy if exists "friendships_select_self" on public.friendships;
create policy "friendships_select_self"
on public.friendships for select
using (owner_id = auth.uid());

drop policy if exists "friendships_insert_self" on public.friendships;
create policy "friendships_insert_self"
on public.friendships for insert
with check (owner_id = auth.uid());

drop policy if exists "settings_select_authenticated" on public.app_settings;
create policy "settings_select_authenticated"
on public.app_settings for select
to authenticated
using (true);

drop policy if exists "settings_update_admin" on public.app_settings;
create policy "settings_update_admin"
on public.app_settings for update
using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin))
with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin));

drop policy if exists "settings_insert_admin" on public.app_settings;
create policy "settings_insert_admin"
on public.app_settings for insert
with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin));
