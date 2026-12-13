-- GoosePick database setup.
-- Paste this whole file into Supabase: SQL Editor -> New query -> Run.
-- Safe to run more than once.

-- one row per pick (the host makes it)
create table if not exists public.picks (
  id          text primary key check (char_length(id) between 6 and 16),
  host        text not null check (char_length(host) <= 40),
  settings    jsonb not null,
  created_at  timestamptz not null default now()
);

-- everything that happens in a pick: joins, votes, leaving, ties...
create table if not exists public.pick_events (
  id          bigint generated always as identity primary key,
  pick_id     text not null references public.picks(id) on delete cascade,
  actor       text not null check (char_length(actor) <= 40),
  kind        text not null check (kind in ('join','unjoin','leave','cancel','start','vote','unvote','close','nudge','tie','rmvote','redeal')),
  data        jsonb not null default '{}'::jsonb check (pg_column_size(data) < 8000),
  created_at  timestamptz not null default now()
);
create index if not exists pick_events_pick_idx on public.pick_events (pick_id, id);

-- For now anyone with a pick link can read it and add to it, but nobody can
-- change or delete what's there. Real accounts (phone/email codes) come next
-- and these rules get tighter then.
alter table public.picks enable row level security;
alter table public.pick_events enable row level security;

drop policy if exists "read picks" on public.picks;
create policy "read picks" on public.picks for select using (true);
drop policy if exists "make picks" on public.picks;
create policy "make picks" on public.picks for insert with check (true);

drop policy if exists "read events" on public.pick_events;
create policy "read events" on public.pick_events for select using (true);
drop policy if exists "add events" on public.pick_events;
create policy "add events" on public.pick_events for insert
  with check (exists (select 1 from public.picks p where p.id = pick_id and p.created_at > now() - interval '2 days'));

-- live updates: phones get pinged the moment something happens
do $$ begin
  alter publication supabase_realtime add table public.pick_events;
exception when duplicate_object then null; end $$;

-- old picks clean themselves up (runs when someone makes a new pick)
create or replace function public.cleanup_old_picks() returns trigger language plpgsql security definer set search_path = public as $$
begin
  delete from public.picks where created_at < now() - interval '14 days';
  return new;
end $$;
drop trigger if exists cleanup_old_picks on public.picks;
create trigger cleanup_old_picks after insert on public.picks for each statement execute function public.cleanup_old_picks();

grant select, insert on public.picks, public.pick_events to anon, authenticated;
