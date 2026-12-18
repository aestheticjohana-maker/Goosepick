-- GoosePick database setup.
-- Paste this whole file into Supabase: SQL Editor -> New query -> Run.
-- Safe to run more than once (also safe to run again after an older version).

-- ---------- profiles: one per account ----------
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  username    text not null check (username ~ '^[a-z0-9._]{3,20}$'),
  first_name  text not null check (char_length(btrim(first_name)) between 1 and 24),
  age_ok      boolean not null check (age_ok),          -- said they're 13 or older
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create unique index if not exists profiles_username_key on public.profiles (username);

alter table public.profiles enable row level security;
drop policy if exists "signed in people can see profiles" on public.profiles;
create policy "signed in people can see profiles" on public.profiles for select to authenticated using (true);
drop policy if exists "make your own profile" on public.profiles;
create policy "make your own profile" on public.profiles for insert to authenticated with check (id = auth.uid());
drop policy if exists "change your own profile" on public.profiles;
create policy "change your own profile" on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- "delete my account" button
create or replace function public.delete_my_account() returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  delete from auth.users where id = auth.uid();
end $$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- ---------- picks ----------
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
  data        jsonb not null default '{}'::jsonb,
  created_at  timestamptz not null default now()
);
create index if not exists pick_events_pick_idx on public.pick_events (pick_id, id);
-- size limits (a new deck carries its restaurants, so events can be bigger than before)
alter table public.picks drop constraint if exists picks_settings_size;
alter table public.picks add constraint picks_settings_size check (pg_column_size(settings) < 120000);
alter table public.pick_events drop constraint if exists pick_events_data_check;
alter table public.pick_events drop constraint if exists pick_events_data_size;
alter table public.pick_events add constraint pick_events_data_size check (pg_column_size(data) < 120000);

alter table public.picks enable row level security;
alter table public.pick_events enable row level security;

-- Only signed-in people can see a pick, and only if they have its link (the code).
-- You can only act as yourself. The host's phone may also act for the pretend
-- "sample friends" (ids starting with f-). Nothing can be edited or deleted.
drop policy if exists "read picks" on public.picks;
create policy "read picks" on public.picks for select to authenticated using (true);
drop policy if exists "make picks" on public.picks;
create policy "make picks" on public.picks for insert to authenticated with check (host = auth.uid()::text);

drop policy if exists "read events" on public.pick_events;
create policy "read events" on public.pick_events for select to authenticated using (true);
drop policy if exists "add events" on public.pick_events;
create policy "add events" on public.pick_events for insert to authenticated with check (
  exists (
    select 1 from public.picks p
    where p.id = pick_id
      and p.created_at > now() - interval '2 days'
      and (actor = auth.uid()::text or (actor like 'f-%' and p.host = auth.uid()::text))
  )
);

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

revoke all on public.picks, public.pick_events, public.profiles from anon;
grant select, insert on public.picks, public.pick_events to authenticated;
grant select, insert, update on public.profiles to authenticated;

-- ---------- privacy (Dec 2026) ----------
-- You only see a pick (and its votes) if you started it or joined it with its code.
-- Joining goes through open_pick(code), so nobody can list everyone's picks.
create table if not exists public.pick_members (
  pick_id  text not null references public.picks(id) on delete cascade,
  user_id  uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (pick_id, user_id)
);
alter table public.pick_members enable row level security;
revoke all on public.pick_members from anon, authenticated;

create or replace function public.in_pick(p text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.picks where id = p and host = auth.uid()::text)
      or exists (select 1 from public.pick_members where pick_id = p and user_id = auth.uid());
$$;
revoke all on function public.in_pick(text) from public, anon;
grant execute on function public.in_pick(text) to authenticated;

create or replace function public.open_pick(code text) returns setof public.picks language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if not exists (select 1 from public.picks where id = lower(code) and created_at > now() - interval '2 days') then return; end if;
  insert into public.pick_members (pick_id, user_id) values (lower(code), auth.uid()) on conflict do nothing;
  return query select * from public.picks where id = lower(code);
end $$;
revoke all on function public.open_pick(text) from public, anon;
grant execute on function public.open_pick(text) to authenticated;

drop policy if exists "read picks" on public.picks;
create policy "read picks" on public.picks for select to authenticated using (public.in_pick(id));
drop policy if exists "read events" on public.pick_events;
create policy "read events" on public.pick_events for select to authenticated using (public.in_pick(pick_id));
drop policy if exists "add events" on public.pick_events;
create policy "add events" on public.pick_events for insert to authenticated with check (
  public.in_pick(pick_id) and exists (
    select 1 from public.picks p
    where p.id = pick_id
      and p.created_at > now() - interval '2 days'
      and (actor = auth.uid()::text or (actor like 'f-%' and p.host = auth.uid()::text))
  )
);

-- profiles: you see your own; others' usernames only through username_taken()
drop policy if exists "signed in people can see profiles" on public.profiles;
drop policy if exists "see your own profile" on public.profiles;
create policy "see your own profile" on public.profiles for select to authenticated using (id = auth.uid());
create or replace function public.username_taken(name text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where username = lower(name) and id <> auth.uid());
$$;
revoke all on function public.username_taken(text) from public, anon;
grant execute on function public.username_taken(text) to authenticated;
