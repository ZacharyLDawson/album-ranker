-- Reproducible baseline for existing and fresh databases.
create table if not exists public.rankings (
 user_id uuid not null references auth.users(id) on delete cascade,
 album_key text not null,
 data jsonb not null,
 updated_at timestamptz not null default now(),
 primary key (user_id, album_key)
);
alter table public.rankings enable row level security;
revoke all on public.rankings from public, anon, authenticated;
grant select, insert, update, delete on public.rankings to authenticated;
drop policy if exists "Users can view their own rankings" on public.rankings;
drop policy if exists "Users can create their own rankings" on public.rankings;
drop policy if exists "Users can update their own rankings" on public.rankings;
drop policy if exists "Users can delete their own rankings" on public.rankings;
create policy "Users can view their own rankings" on public.rankings for select to authenticated using ((select auth.uid()) = user_id);
create policy "Users can create their own rankings" on public.rankings for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Users can update their own rankings" on public.rankings for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Users can delete their own rankings" on public.rankings for delete to authenticated using ((select auth.uid()) = user_id);

-- Additive private social infrastructure. No browser access or automatic publishing.
create schema if not exists album_ranker_private;
revoke all on schema album_ranker_private from public, anon, authenticated;
create table album_ranker_private.profiles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 username text not null unique check (username ~ '^[a-z0-9_]{3,24}$'),
 display_name text check (char_length(display_name) <= 60),
 avatar_url text check (char_length(avatar_url) <= 2048),
 visibility text not null default 'private' check (visibility in ('private','public')),
 created_at timestamptz not null default now()
);
create table album_ranker_private.albums (
 id uuid primary key default gen_random_uuid(),
 title text not null check (char_length(title) between 1 and 500),
 artist text not null check (char_length(artist) between 1 and 500),
 release_date date,
 edition text,
 artwork_url text,
 created_at timestamptz not null default now()
);
create table album_ranker_private.album_provider_ids (
 provider text not null check (provider in ('itunes','deezer')),
 provider_id text not null check (char_length(provider_id) between 1 and 200),
 album_id uuid not null references album_ranker_private.albums(id) on delete cascade,
 primary key(provider,provider_id)
);
create index album_provider_album_idx on album_ranker_private.album_provider_ids(album_id);
create table album_ranker_private.album_tracks (
 id uuid primary key default gen_random_uuid(),
 album_id uuid not null references album_ranker_private.albums(id) on delete cascade,
 disc_number integer not null default 1 check (disc_number > 0),
 track_number integer not null check (track_number > 0),
 title text not null check (char_length(title) between 1 and 500),
 unique(album_id,disc_number,track_number)
);
create table album_ranker_private.track_provider_ids (
 provider text not null check (provider in ('itunes','deezer')),
 provider_id text not null check (char_length(provider_id) between 1 and 200),
 track_id uuid not null references album_ranker_private.album_tracks(id) on delete cascade,
 primary key(provider,provider_id)
);
create index track_provider_track_idx on album_ranker_private.track_provider_ids(track_id);
create table album_ranker_private.ranking_album_links (
 user_id uuid not null,
 album_key text not null,
 album_id uuid not null references album_ranker_private.albums(id) on delete restrict,
 primary key(user_id,album_key),
 foreign key(user_id,album_key) references public.rankings(user_id,album_key) on delete cascade
);
create index ranking_album_link_album_idx on album_ranker_private.ranking_album_links(album_id);
create table album_ranker_private.published_rankings (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references album_ranker_private.profiles(user_id) on delete cascade,
 album_key text not null,
 published_at timestamptz not null default now(),
 unique(user_id,album_key),
 foreign key(user_id,album_key) references public.rankings(user_id,album_key) on delete cascade
);
create table album_ranker_private.follows (
 follower_id uuid not null references album_ranker_private.profiles(user_id) on delete cascade,
 followed_id uuid not null references album_ranker_private.profiles(user_id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(follower_id,followed_id),
 check(follower_id <> followed_id)
);
create index follows_followed_idx on album_ranker_private.follows(followed_id);
create table album_ranker_private.blocks (
 blocker_id uuid not null references album_ranker_private.profiles(user_id) on delete cascade,
 blocked_id uuid not null references album_ranker_private.profiles(user_id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(blocker_id,blocked_id),
 check(blocker_id <> blocked_id)
);
create index blocks_blocked_idx on album_ranker_private.blocks(blocked_id);
create table album_ranker_private.reports (
 id uuid primary key default gen_random_uuid(),
 reporter_id uuid not null references album_ranker_private.profiles(user_id) on delete cascade,
 reported_id uuid not null references album_ranker_private.profiles(user_id) on delete cascade,
 reason text not null check (char_length(reason) between 1 and 1000),
 status text not null default 'pending' check (status in ('pending','reviewed','resolved')),
 created_at timestamptz not null default now(),
 check(reporter_id <> reported_id)
);
create index reports_reporter_idx on album_ranker_private.reports(reporter_id);
create index reports_reported_idx on album_ranker_private.reports(reported_id);
do $$
declare t record;
begin
 for t in select tablename from pg_tables where schemaname='album_ranker_private' loop
  execute format('alter table album_ranker_private.%I enable row level security',t.tablename);
 end loop;
end $$;
revoke all on all tables in schema album_ranker_private from public, anon, authenticated;

-- Server-owned revision metadata. Legacy clients continue to use their existing JSON format.
alter table public.rankings add column server_updated_at timestamptz not null default now();
alter table public.rankings add column revision bigint not null default 1;
create function album_ranker_private.stamp_ranking() returns trigger
language plpgsql security invoker set search_path = '' as $$
begin
 new.server_updated_at := statement_timestamp();
 if tg_op = 'INSERT' then new.revision := 1; else new.revision := old.revision + 1; end if;
 return new;
end $$;
revoke all on function album_ranker_private.stamp_ranking() from public, anon, authenticated;
create trigger stamp_ranking before insert or update on public.rankings for each row execute function album_ranker_private.stamp_ranking();
create index rankings_user_recent_idx on public.rankings(user_id,server_updated_at desc,album_key);

-- Atomic owner-only favourite update; preserves rating and export fields.
create function public.set_ranking_favourite(p_album_key text, p_favourite boolean)
returns jsonb language sql volatile security invoker set search_path = '' as $$
 update public.rankings
 set data = data || jsonb_build_object('favorite',p_favourite,'favoriteUpdatedAt',floor(extract(epoch from statement_timestamp())*1000)::bigint),
 updated_at = statement_timestamp()
 where user_id = (select auth.uid()) and album_key = p_album_key and p_favourite is not null
 returning data;
$$;
revoke all on function public.set_ranking_favourite(text,boolean) from public, anon, authenticated;
grant execute on function public.set_ranking_favourite(text,boolean) to authenticated;

-- Owner-only lightweight summary endpoint. No community scores.
create view public.ranking_summaries with (security_invoker = true) as
select r.user_id,r.album_key,r.data->>'title' as title,r.data->>'artist' as artist,
 r.data->>'year' as year,r.data->'artUrls'->>0 as artwork_url,
 r.data->'favorite' = 'true'::jsonb as favourite,
 case when jsonb_typeof(r.data->'tracks')='array' then jsonb_array_length(r.data->'tracks') else 0 end as track_count,
 r.updated_at,r.server_updated_at,r.revision
from public.rankings r;
revoke all on public.ranking_summaries from public, anon, authenticated;
grant select on public.ranking_summaries to authenticated;
