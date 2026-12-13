-- GoosePick database (draft). Run in the Supabase SQL editor once a project exists.
-- Guess: this is a starting shape; it will change as the real backend gets built.

create table profiles (
  id uuid primary key references auth.users on delete cascade,
  first_name text not null,
  username text unique not null,          -- unique, can be changed later
  photo_url text,
  birthday date not null,                 -- app is 13+
  created_at timestamptz default now()
);

create table friendships (
  user_id uuid references profiles on delete cascade,
  friend_id uuid references profiles on delete cascade,
  status text not null default 'pending', -- pending | accepted | blocked
  created_at timestamptz default now(),
  primary key (user_id, friend_id)
);

create table saved_groups (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references profiles on delete cascade,
  name text not null,
  member_ids uuid[] not null
);

create table picks (
  id uuid primary key default gen_random_uuid(),
  host_id uuid references profiles on delete cascade,
  settings jsonb not null,                -- where, distance, price, timer, cuisines, dietary, show_who_liked
  area_label text not null,               -- "near Main St". Never an exact location.
  deck jsonb not null,                    -- place ids in order
  starts_at timestamptz,                  -- null = now
  swiping_ends_at timestamptz,
  status text not null default 'inviting',-- inviting | swiping | revealed | ended
  winner_place_id text,
  created_at timestamptz default now()
);

create table pick_members (
  pick_id uuid references picks on delete cascade,
  user_id uuid references profiles on delete cascade,
  joined boolean default false,
  finished boolean default false,
  left_pick boolean default false,
  primary key (pick_id, user_id)
);

create table votes (
  pick_id uuid references picks on delete cascade,
  user_id uuid references profiles on delete cascade,
  place_id text not null,
  vote text not null check (vote in ('goose', 'duck')),
  primary key (pick_id, user_id, place_id)
);

-- Row level security: people only see picks they're members of,
-- and only their accepted friends. Policies to be written with the backend.
alter table profiles enable row level security;
alter table friendships enable row level security;
alter table saved_groups enable row level security;
alter table picks enable row level security;
alter table pick_members enable row level security;
alter table votes enable row level security;
