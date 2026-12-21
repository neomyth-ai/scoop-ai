-- Scoop.ai (created by NeoMyth) — Supabase Free Tier Cloud Sync Schema
-- Run once inside Supabase Dashboard -> SQL Editor -> New Query

create table if not exists public.scoop_user_state (
  user_id uuid primary key references auth.users (id) on delete cascade,
  updated_at double precision not null default extract(epoch from now()),
  state_json jsonb not null default '{}'::jsonb
);

-- Enable Row Level Security so every user can ONLY read and write their own data
alter table public.scoop_user_state enable row level security;

drop policy if exists "Users read own scoop state" on public.scoop_user_state;
create policy "Users read own scoop state"
  on public.scoop_user_state
  for select
  using (auth.uid() = user_id);

drop policy if exists "Users insert own scoop state" on public.scoop_user_state;
create policy "Users insert own scoop state"
  on public.scoop_user_state
  for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users update own scoop state" on public.scoop_user_state;
create policy "Users update own scoop state"
  on public.scoop_user_state
  for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users delete own scoop state" on public.scoop_user_state;
create policy "Users delete own scoop state"
  on public.scoop_user_state
  for delete
  using (auth.uid() = user_id);
