create extension if not exists pgcrypto;

create table if not exists public.agent_tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  description text not null check (char_length(description) between 1 and 20000),
  status text not null default 'queued' check (status in ('queued','running','completed','failed')),
  result text,
  output_files jsonb not null default '[]'::jsonb,
  error text,
  attempts integer not null default 0,
  max_attempts integer not null default 3,
  locked_at timestamptz,
  started_at timestamptz,
  finished_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists agent_tasks_status_created_idx on public.agent_tasks(status, created_at);
create index if not exists agent_tasks_user_created_idx on public.agent_tasks(user_id, created_at desc);

alter table public.agent_tasks enable row level security;

create policy "Users read own tasks" on public.agent_tasks
for select to authenticated using ((select auth.uid()) = user_id);

create policy "Users create own tasks" on public.agent_tasks
for insert to authenticated with check ((select auth.uid()) = user_id);

create policy "Users update own tasks" on public.agent_tasks
for update to authenticated using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

grant select, insert, update on public.agent_tasks to authenticated;

create or replace function public.claim_agent_task()
returns setof public.agent_tasks
language sql
security invoker
set search_path = ''
as $$
  update public.agent_tasks
  set status = 'running',
      locked_at = now(),
      started_at = coalesce(started_at, now()),
      attempts = attempts + 1,
      updated_at = now()
  where id = (
    select id from public.agent_tasks
    where status = 'queued' and attempts < max_attempts
    order by created_at
    for update skip locked
    limit 1
  )
  returning *;
$$;

-- Only the service-role worker should invoke the claim RPC.
revoke all on function public.claim_agent_task() from public, anon, authenticated;
grant execute on function public.claim_agent_task() to service_role;
