-- GoosePick friends, saved groups and in-app invites.
-- Run this AFTER schema.sql: SQL Editor -> New query -> paste this whole file -> Run.
-- Safe to run more than once.
--
-- The rules, in plain words:
--  * You add friends by their exact username. They have to say yes.
--  * Nobody can browse or search other people. You only ever see your friends'
--    first name and username, and the requests sent to you.
--  * Blocking someone removes them as a friend, hides you from them
--    (to them it looks like your username doesn't exist) and stops their invites.
--  * Saved groups are your own list. Only friends can be in them.
--  * Only the person who started a pick can invite people from the app,
--    and only their friends.
--  * Every change goes through the functions below; the tables themselves
--    can't be written to directly from the app.

-- ---------- tables ----------
create table if not exists public.friendships (
  a          uuid not null references auth.users(id) on delete cascade,  -- who asked
  b          uuid not null references auth.users(id) on delete cascade,  -- who was asked
  status     text not null default 'pending' check (status in ('pending','friends')),
  created_at timestamptz not null default now(),
  primary key (a, b),
  check (a <> b)
);
create unique index if not exists friendships_pair_key on public.friendships (least(a, b), greatest(a, b));
create index if not exists friendships_b_idx on public.friendships (b);

create table if not exists public.blocks (
  blocker    uuid not null references auth.users(id) on delete cascade,
  blocked    uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker, blocked),
  check (blocker <> blocked)
);
create index if not exists blocks_blocked_idx on public.blocks (blocked);

create table if not exists public.saved_groups (
  id         uuid primary key default gen_random_uuid(),
  owner      uuid not null references auth.users(id) on delete cascade,
  name       text not null check (char_length(btrim(name)) between 1 and 30),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists saved_groups_owner_idx on public.saved_groups (owner);

create table if not exists public.saved_group_members (
  group_id uuid not null references public.saved_groups(id) on delete cascade,
  user_id  uuid not null references auth.users(id) on delete cascade,
  primary key (group_id, user_id)
);
create index if not exists saved_group_members_user_idx on public.saved_group_members (user_id);

create table if not exists public.pick_invites (
  pick_id    text not null references public.picks(id) on delete cascade,
  from_user  uuid not null references auth.users(id) on delete cascade,
  to_user    uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (pick_id, to_user)
);
create index if not exists pick_invites_to_idx on public.pick_invites (to_user, created_at);

alter table public.friendships enable row level security;
alter table public.blocks enable row level security;
alter table public.saved_groups enable row level security;
alter table public.saved_group_members enable row level security;
alter table public.pick_invites enable row level security;
revoke all on public.friendships, public.blocks, public.saved_groups, public.saved_group_members, public.pick_invites from anon, authenticated;

-- the only thing the app reads directly: your own invites (so the "you're invited" ping can be live)
drop policy if exists "see invites sent to you" on public.pick_invites;
create policy "see invites sent to you" on public.pick_invites for select to authenticated using (to_user = auth.uid());
grant select on public.pick_invites to authenticated;
do $$ begin
  alter publication supabase_realtime add table public.pick_invites;
exception when duplicate_object then null; end $$;

-- ---------- helpers (not callable from the app) ----------
create or replace function public.gp_friends(x uuid, y uuid) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.friendships
                 where status = 'friends' and ((a = x and b = y) or (a = y and b = x)));
$$;
create or replace function public.gp_blocked(x uuid, y uuid) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.blocks where (blocker = x and blocked = y) or (blocker = y and blocked = x));
$$;
-- when two people stop being friends: take them out of each other's groups and invites
create or replace function public.gp_unlink(x uuid, y uuid) returns void language sql security definer set search_path = public as $$
  delete from public.friendships where (a = x and b = y) or (a = y and b = x);
  delete from public.saved_group_members m using public.saved_groups g
    where m.group_id = g.id and ((g.owner = x and m.user_id = y) or (g.owner = y and m.user_id = x));
  delete from public.pick_invites where (from_user = x and to_user = y) or (from_user = y and to_user = x);
$$;
revoke all on function public.gp_friends(uuid, uuid), public.gp_blocked(uuid, uuid), public.gp_unlink(uuid, uuid) from public, anon, authenticated;

create or replace function public.gp_me() returns uuid language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if not exists (select 1 from public.profiles where id = auth.uid()) then raise exception 'make your profile first'; end if;
  return auth.uid();
end $$;
revoke all on function public.gp_me() from public, anon, authenticated;

-- ---------- friends ----------
-- returns: sent | friends (they had already asked you, so now you're friends) | already | pending | self | not_found | slow_down
create or replace function public.add_friend(name text) returns text language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me(); them uuid; fr public.friendships;
begin
  select id into them from public.profiles where username = lower(btrim(coalesce(name, '')));
  if them is null or public.gp_blocked(me, them) then return 'not_found'; end if;
  if them = me then return 'self'; end if;
  select * into fr from public.friendships where (a = me and b = them) or (a = them and b = me);
  if found then
    if fr.status = 'friends' then return 'already'; end if;
    if fr.a = me then return 'pending'; end if;
    update public.friendships set status = 'friends' where a = them and b = me;
    return 'friends';
  end if;
  if (select count(*) from public.friendships where a = me and created_at > now() - interval '1 day') >= 50 then return 'slow_down'; end if;
  insert into public.friendships (a, b) values (me, them);
  return 'sent';
end $$;

create or replace function public.answer_friend(other uuid, yes boolean) returns void language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  if yes then update public.friendships set status = 'friends' where a = other and b = me and status = 'pending';
  else delete from public.friendships where a = other and b = me and status = 'pending'; end if;
end $$;

-- also cancels a request you sent
create or replace function public.remove_friend(other uuid) returns void language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  perform public.gp_unlink(me, other);
end $$;

create or replace function public.block_user(other uuid) returns void language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  if other is null or other = me or not exists (select 1 from auth.users where id = other) then return; end if;
  perform public.gp_unlink(me, other);
  insert into public.blocks (blocker, blocked) values (me, other) on conflict do nothing;
end $$;

create or replace function public.unblock_user(other uuid) returns void language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  delete from public.blocks where blocker = me and blocked = other;
end $$;

-- everyone on your friends screen. status: friends | incoming | outgoing | blocked
create or replace function public.my_friends() returns table (id uuid, username text, first_name text, status text, since timestamptz)
language plpgsql stable security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  return query
    select p.id, p.username, p.first_name,
           case when f.status = 'friends' then 'friends' when f.a = me then 'outgoing' else 'incoming' end,
           f.created_at
      from public.friendships f
      join public.profiles p on p.id = case when f.a = me then f.b else f.a end
     where f.a = me or f.b = me
    union all
    select p.id, p.username, p.first_name, 'blocked', bl.created_at
      from public.blocks bl join public.profiles p on p.id = bl.blocked
     where bl.blocker = me;
end $$;

-- ---------- saved groups ----------
-- make a group (gid null) or change one of yours. Only your friends can be in it.
create or replace function public.save_group(gid uuid, gname text, members uuid[]) returns uuid language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me(); m uuid; clean uuid[];
begin
  if gname is null or char_length(btrim(gname)) not between 1 and 30 then raise exception 'group names are 1 to 30 characters'; end if;
  select coalesce(array_agg(distinct x), '{}') into clean from unnest(coalesce(members, '{}')) x where x <> me;
  if cardinality(clean) = 0 then raise exception 'add at least one friend'; end if;
  if cardinality(clean) > 100 then raise exception 'too many people in one group'; end if;
  foreach m in array clean loop
    if not public.gp_friends(me, m) then raise exception 'you can only add friends to a group'; end if;
  end loop;
  if gid is null then
    if (select count(*) from public.saved_groups where owner = me) >= 40 then raise exception 'that''s a lot of groups. delete one first'; end if;
    insert into public.saved_groups (owner, name) values (me, btrim(gname)) returning id into gid;
  else
    update public.saved_groups set name = btrim(gname), updated_at = now() where id = gid and owner = me;
    if not found then raise exception 'group not found'; end if;
    delete from public.saved_group_members where group_id = gid;
  end if;
  insert into public.saved_group_members (group_id, user_id) select gid, unnest(clean);
  return gid;
end $$;

create or replace function public.delete_group(gid uuid) returns void language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  delete from public.saved_groups where id = gid and owner = me;
end $$;

create or replace function public.my_groups() returns table (id uuid, name text, members uuid[], created_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  return query
    select g.id, g.name,
           coalesce(array_agg(m.user_id) filter (where m.user_id is not null), '{}'),
           g.created_at
      from public.saved_groups g
      left join public.saved_group_members m on m.group_id = g.id
     where g.owner = me
     group by g.id
     order by g.updated_at desc;
end $$;

-- ---------- in-app invites ----------
-- the person who started a pick invites friends to it. returns how many were invited.
create or replace function public.invite_friends(p text, who uuid[]) returns integer language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me(); n integer;
begin
  if not exists (select 1 from public.picks where id = p and host = me::text and created_at > now() - interval '1 day') then
    raise exception 'only the person who started the pick can invite';
  end if;
  if cardinality(coalesce(who, '{}')) > 100 then raise exception 'too many people'; end if;
  insert into public.pick_invites (pick_id, from_user, to_user)
    select p, me, x from unnest(who) x
     where x <> me and public.gp_friends(me, x) and not public.gp_blocked(me, x)
    on conflict do nothing;
  get diagnostics n = row_count;
  return n;
end $$;

-- invites waiting for you: still in the lobby, from someone who's still your friend
create or replace function public.my_invites() returns table (pick_id text, from_id uuid, from_first text, from_username text, created_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  return query
    select i.pick_id, i.from_user, p.first_name, p.username, i.created_at
      from public.pick_invites i
      join public.profiles p on p.id = i.from_user
      join public.picks k on k.id = i.pick_id
     where i.to_user = me
       and i.created_at > now() - interval '12 hours'
       and public.gp_friends(me, i.from_user)
       and not exists (select 1 from public.pick_members pm where pm.pick_id = i.pick_id and pm.user_id = me)
       and not exists (select 1 from public.pick_events e where e.pick_id = i.pick_id and e.kind in ('start', 'cancel'))
     order by i.created_at desc
     limit 20;
end $$;

create or replace function public.dismiss_invite(p text) returns void language plpgsql security definer set search_path = public as $$
declare me uuid := public.gp_me();
begin
  delete from public.pick_invites where pick_id = p and to_user = me;
end $$;

-- who can call what
revoke all on function public.add_friend(text), public.answer_friend(uuid, boolean), public.remove_friend(uuid),
  public.block_user(uuid), public.unblock_user(uuid), public.my_friends(),
  public.save_group(uuid, text, uuid[]), public.delete_group(uuid), public.my_groups(),
  public.invite_friends(text, uuid[]), public.my_invites(), public.dismiss_invite(text) from public, anon;
grant execute on function public.add_friend(text), public.answer_friend(uuid, boolean), public.remove_friend(uuid),
  public.block_user(uuid), public.unblock_user(uuid), public.my_friends(),
  public.save_group(uuid, text, uuid[]), public.delete_group(uuid), public.my_groups(),
  public.invite_friends(text, uuid[]), public.my_invites(), public.dismiss_invite(text) to authenticated;
