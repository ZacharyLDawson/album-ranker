
-- Add opt-in sharing, approval-based relationships, and restricted social RPCs.
-- Existing ranking data and policies are untouched.
alter table album_ranker_private.follows add column status text not null default 'pending' check (status in ('pending','accepted'));
alter table album_ranker_private.published_rankings add column snapshot jsonb;
alter table album_ranker_private.published_rankings add column match_key text;
create unique index published_user_match_idx on album_ranker_private.published_rankings(user_id,match_key) where match_key is not null;
create index published_recent_idx on album_ranker_private.published_rankings(user_id,published_at desc);
create table album_ranker_private.social_limits (
 user_id uuid not null references auth.users(id) on delete cascade,
 action text not null,
 day date not null,
 used integer not null check(used>0),
 primary key(user_id,action,day)
);
alter table album_ranker_private.social_limits enable row level security;
revoke all on album_ranker_private.social_limits from public, anon, authenticated;

-- Private helpers use a fixed search path; no raw table grants to clients.
create function album_ranker_private.is_blocked(a uuid,b uuid) returns boolean
language sql stable security invoker set search_path='' as $$
 select exists(select 1 from album_ranker_private.blocks where (blocker_id=a and blocked_id=b) or (blocker_id=b and blocked_id=a));
$$;
create function album_ranker_private.consume_social_limit(u uuid,k text,cap integer) returns void
language plpgsql security invoker set search_path='' as $$
declare n integer;
begin
 insert into album_ranker_private.social_limits(user_id,action,day,used) values(u,k,current_date,1)
 on conflict(user_id,action,day) do update set used=album_ranker_private.social_limits.used+1
 returning used into n;
 if n>cap then raise exception 'Daily action limit reached. Try again tomorrow.'; end if;
end $$;

create function album_ranker_private.social_read(p_action text,p_username text) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare
 u uuid:=auth.uid(); target album_ranker_private.profiles%rowtype; me album_ranker_private.profiles%rowtype;
 output jsonb; allowed boolean; relation text; reciprocal boolean; total integer; delta numeric;
begin
 if u is not null then select * into me from album_ranker_private.profiles where user_id=u; end if;
 if p_action='home' then
  if u is null then raise exception 'Sign in first'; end if;
  if me.user_id is null then return jsonb_build_object('profile',null); end if;
  return jsonb_build_object(
   'profile',jsonb_build_object('username',me.username,'visibility',me.visibility),
   'collection',coalesce((select jsonb_agg(to_jsonb(q) order by q.updated_at desc,q.album_key) from
    (select r.album_key,r.data->>'title' as title,r.data->>'artist' as artist,r.updated_at,
     exists(select 1 from album_ranker_private.published_rankings s where s.user_id=u and s.album_key=r.album_key and s.snapshot is not null) as published
     from public.rankings r where r.user_id=u order by r.updated_at desc,r.album_key limit 200) q),'[]'::jsonb),
   'published',coalesce((select jsonb_agg(s.snapshot||jsonb_build_object('album_key',s.album_key,'published_at',s.published_at) order by s.published_at desc)
    from album_ranker_private.published_rankings s where s.user_id=u and s.snapshot is not null),'[]'::jsonb),
   'incoming',coalesce((select jsonb_agg(jsonb_build_object('username',p.username) order by f.created_at desc) from album_ranker_private.follows f join album_ranker_private.profiles p on p.user_id=f.follower_id where f.followed_id=u and f.status='pending' and not album_ranker_private.is_blocked(u,p.user_id)),'[]'::jsonb),
   'outgoing',coalesce((select jsonb_agg(jsonb_build_object('username',p.username,'status',f.status) order by p.username) from album_ranker_private.follows f join album_ranker_private.profiles p on p.user_id=f.followed_id where f.follower_id=u and not album_ranker_private.is_blocked(u,p.user_id)),'[]'::jsonb),
   'followers',coalesce((select jsonb_agg(jsonb_build_object('username',p.username) order by p.username) from album_ranker_private.follows f join album_ranker_private.profiles p on p.user_id=f.follower_id where f.followed_id=u and f.status='accepted' and not album_ranker_private.is_blocked(u,p.user_id)),'[]'::jsonb),
   'blocked',coalesce((select jsonb_agg(jsonb_build_object('username',p.username) order by p.username) from album_ranker_private.blocks b join album_ranker_private.profiles p on p.user_id=b.blocked_id where b.blocker_id=u),'[]'::jsonb),
   'feed',coalesce((select jsonb_agg(to_jsonb(q) order by q.published_at desc) from
    (select p.username,s.snapshot,s.published_at from album_ranker_private.follows f join album_ranker_private.profiles p on p.user_id=f.followed_id join album_ranker_private.published_rankings s on s.user_id=p.user_id where f.follower_id=u and f.status='accepted' and s.snapshot is not null and not album_ranker_private.is_blocked(u,p.user_id) order by s.published_at desc limit 50) q),'[]'::jsonb));
 end if;
 if p_action not in ('profile','taste') or p_username is null or p_username !~ '^[a-z0-9_]{3,24}$' then return null; end if;
 select * into target from album_ranker_private.profiles where username=p_username;
 if target.user_id is null or (u is not null and album_ranker_private.is_blocked(u,target.user_id)) then return null; end if;
 select f.status into relation from album_ranker_private.follows f where f.follower_id=u and f.followed_id=target.user_id;
 reciprocal:=exists(select 1 from album_ranker_private.follows f where f.follower_id=target.user_id and f.followed_id=u and f.status='accepted');
 allowed:=coalesce(target.user_id=u or target.visibility='public' or relation='accepted',false);
 if p_action='profile' then
  if not allowed and me.user_id is null then return null; end if;
  return jsonb_build_object('username',target.username,'visibility',target.visibility,'own',coalesce(u=target.user_id,false),'accessible',allowed,
   'relation',coalesce(relation,'none'),'mutual',coalesce(relation='accepted' and reciprocal,false),
   'rankings',case when allowed then coalesce((select jsonb_agg(s.snapshot||jsonb_build_object('published_at',s.published_at) order by s.published_at desc) from album_ranker_private.published_rankings s where s.user_id=target.user_id and s.snapshot is not null),'[]'::jsonb) else '[]'::jsonb end);
 end if;
 if u is null or me.user_id is null or target.user_id=u or relation is distinct from 'accepted' or not reciprocal then raise exception 'Taste comparison requires mutual approved follows'; end if;
 with matches as (
  select a.snapshot->>'title' as title,a.snapshot->>'artist' as artist,
    (a.snapshot->>'score')::numeric as yours,(b.snapshot->>'score')::numeric as theirs
  from album_ranker_private.published_rankings a join album_ranker_private.published_rankings b on a.match_key=b.match_key
  where a.user_id=u and b.user_id=target.user_id and a.snapshot is not null and b.snapshot is not null
 )
 select count(*),avg(abs(yours-theirs)),coalesce(jsonb_agg(jsonb_build_object('title',title,'artist',artist,'yours',yours,'theirs',theirs) order by abs(yours-theirs) desc,title),'[]'::jsonb)
 into total,delta,output from matches;
 return jsonb_build_object('username',target.username,'shared',total,'mean_difference',round(delta,2),'agreement',case when total>=5 then round(greatest(0,100-10*delta)) else null end,'matches',output);
end $$;

create function album_ranker_private.social_write(p_action text,p_value text,p_album_key text,p_reason text) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare
 u uuid:=auth.uid(); me album_ranker_private.profiles%rowtype; target uuid; row_data jsonb;
 tr jsonb; names jsonb:='[]'::jsonb; total numeric:=0; n integer:=0; scale numeric; score numeric; title text; artist text; yr text; art text; match text; snap jsonb;
begin
 if u is null then raise exception 'Sign in first'; end if;
 -- Serialize writes per caller; pair-specific lock below prevents block/follow races.
 perform pg_advisory_xact_lock(hashtextextended('album-social-user:'||u::text,0));
 select * into me from album_ranker_private.profiles where user_id=u;
 if p_action='create' then
  if me.user_id is not null then raise exception 'A profile already exists'; end if;
  if p_value is null or p_value !~ '^[a-z0-9_]{3,24}$' then raise exception 'Use 3–24 lowercase letters, numbers or underscores'; end if;
  if p_value in ('admin','administrator','support','moderator','album_ranker','albumranker','system') then raise exception 'Choose another alias'; end if;
  insert into album_ranker_private.profiles(user_id,username) values(u,p_value);
  return jsonb_build_object('ok',true);
 end if;
 if me.user_id is null then raise exception 'Create a profile first'; end if;
 if p_action='visibility' then
  if p_value not in ('private','public') or p_value is null then raise exception 'Invalid visibility'; end if;
  update album_ranker_private.profiles set visibility=p_value where user_id=u;
 elsif p_action='publish' then
  if p_album_key is null or char_length(p_album_key)>1200 then raise exception 'Invalid ranking'; end if;
  select data into row_data from public.rankings where user_id=u and album_key=p_album_key;
  if row_data is null then raise exception 'Save the ranking first'; end if;
  if not exists(select 1 from album_ranker_private.published_rankings where user_id=u and album_key=p_album_key) and (select count(*) from album_ranker_private.published_rankings where user_id=u)>=200 then raise exception 'Limit of 200 shared albums reached'; end if;
  if jsonb_typeof(row_data->'scaleMax') is distinct from 'number' or jsonb_typeof(row_data->'tracks') is distinct from 'array' then raise exception 'Invalid ranking data'; end if;
  scale:=(row_data->>'scaleMax')::numeric;
  if scale not in (5,10) or jsonb_array_length(row_data->'tracks') not between 1 and 500 then raise exception 'Invalid ranking data'; end if;
  title:=trim(row_data->>'title');artist:=trim(row_data->>'artist');yr:=coalesce(row_data->>'year','');
  if title is null or artist is null or char_length(title) not between 1 and 500 or char_length(artist)>500 then raise exception 'Invalid album metadata'; end if;
  if yr !~ '^[0-9]{4}$' then yr:=''; end if;
  for tr in select value from jsonb_array_elements(row_data->'tracks') loop
   if jsonb_typeof(tr->'rating') is distinct from 'number' or jsonb_typeof(tr->'name') is distinct from 'string' or char_length(trim(tr->>'name')) not between 1 and 500 then raise exception 'Invalid track rating'; end if;
   score:=(tr->>'rating')::numeric;
   if score<0 or score>scale then raise exception 'Invalid track rating'; end if;
   total:=total+score; n:=n+1;
   names:=names||jsonb_build_array(lower(trim(tr->>'name')));
  end loop;
  art:=row_data->'artUrls'->>0;
  if art is null or char_length(art)>2048 or art !~ '^https://(is[0-9]+-ssl[.]mzstatic[.]com|[a-z0-9-]+[.]dzcdn[.]net)/[A-Za-z0-9_./%+~-]+$' then art:=null; end if;
  match:=encode(sha256(convert_to(jsonb_build_array(lower(title),lower(artist),yr,names)::text,'UTF8')),'hex');
  snap:=jsonb_build_object('title',title,'artist',artist,'year',yr,'score',round(total/n*10/scale,2),'track_count',n,'artwork_url',art);
  insert into album_ranker_private.published_rankings(user_id,album_key,snapshot,match_key,published_at)
  values(u,p_album_key,snap,match,statement_timestamp())
  on conflict(user_id,album_key) do update set snapshot=excluded.snapshot,match_key=excluded.match_key,published_at=excluded.published_at;
 elsif p_action='unpublish' then
  delete from album_ranker_private.published_rankings where user_id=u and album_key=p_album_key;
 elsif p_action in ('follow','unfollow','accept','decline','remove_follower','block','unblock','report') then
  if p_value is null or p_value !~ '^[a-z0-9_]{3,24}$' then raise exception 'Invalid alias'; end if;
  select user_id into target from album_ranker_private.profiles where username=p_value;
  if target is null or target=u then raise exception 'Profile unavailable'; end if;
  perform pg_advisory_xact_lock(hashtextextended('album-social-pair:'||least(u,target)::text||':'||greatest(u,target)::text,0));
  if p_action='block' then
   insert into album_ranker_private.blocks(blocker_id,blocked_id) values(u,target) on conflict do nothing;
   delete from album_ranker_private.follows where (follower_id=u and followed_id=target) or (follower_id=target and followed_id=u);
  elsif p_action='unblock' then
   delete from album_ranker_private.blocks where blocker_id=u and blocked_id=target;
  elsif p_action='report' then
   if p_reason is null or p_reason not in ('harassment','impersonation','unsafe_profile','spam','other') then raise exception 'Select a report reason'; end if;
   if exists(select 1 from album_ranker_private.reports where reporter_id=u and reported_id=target and status='pending') then raise exception 'A report is already pending'; end if;
   perform album_ranker_private.consume_social_limit(u,'report',5);
   insert into album_ranker_private.reports(reporter_id,reported_id,reason) values(u,target,p_reason);
  else
   if album_ranker_private.is_blocked(u,target) then raise exception 'Profile unavailable'; end if;
   if p_action='follow' then
    if not exists(select 1 from album_ranker_private.follows where follower_id=u and followed_id=target) then
     if (select count(*) from album_ranker_private.follows where follower_id=u)>=200 then raise exception 'Following limit reached'; end if;
     if (select count(*) from album_ranker_private.follows where followed_id=target)>=500 then raise exception 'Profile request limit reached'; end if;
     perform album_ranker_private.consume_social_limit(u,'follow',20);
     insert into album_ranker_private.follows(follower_id,followed_id,status) values(u,target,'pending') on conflict do nothing;
    end if;
   elsif p_action='unfollow' then
    delete from album_ranker_private.follows where follower_id=u and followed_id=target;
   elsif p_action='accept' then
    update album_ranker_private.follows set status='accepted' where follower_id=target and followed_id=u and status='pending';
   elsif p_action='decline' then
    delete from album_ranker_private.follows where follower_id=target and followed_id=u and status='pending';
   elsif p_action='remove_follower' then
    delete from album_ranker_private.follows where follower_id=target and followed_id=u;
   end if;
  end if;
 else raise exception 'Unknown social action';
 end if;
 return jsonb_build_object('ok',true);
end $$;
revoke all on function album_ranker_private.is_blocked(uuid,uuid),album_ranker_private.consume_social_limit(uuid,text,integer),album_ranker_private.social_read(text,text),album_ranker_private.social_write(text,text,text,text) from public,anon,authenticated;
-- Public invoker wrappers expose only the narrow, checked private functions.
grant usage on schema album_ranker_private to anon,authenticated;
grant execute on function album_ranker_private.social_read(text,text) to anon,authenticated;
grant execute on function album_ranker_private.social_write(text,text,text,text) to authenticated;
create function public.social_read(p_action text,p_username text default '') returns jsonb language sql stable security invoker set search_path='' as $$
 select album_ranker_private.social_read(p_action,p_username);
$$;
create function public.social_write(p_action text,p_value text default '',p_album_key text default '',p_reason text default '') returns jsonb language sql volatile security invoker set search_path='' as $$
 select album_ranker_private.social_write(p_action,p_value,p_album_key,p_reason);
$$;
revoke all on function public.social_read(text,text),public.social_write(text,text,text,text) from public,anon,authenticated;
grant execute on function public.social_read(text,text) to anon,authenticated;
grant execute on function public.social_write(text,text,text,text) to authenticated;
-- Keep all tables private even though API wrappers need schema usage.
revoke all on all tables in schema album_ranker_private from public,anon,authenticated;
