-- Run in the Supabase SQL editor. Enable anonymous sign-ins in Auth settings.
create table public.profiles(id uuid primary key references auth.users, username text not null check(length(username) between 1 and 24));
create table public.rounds(id uuid primary key default gen_random_uuid(), player_id uuid not null references auth.users, day date not null, events jsonb not null default '[]', done boolean not null default false, total integer, used boolean not null default false, scores jsonb, started_at timestamptz not null default now(), updated_at timestamptz not null default now(), unique(player_id,day));
create table public.leagues(id uuid primary key default gen_random_uuid(), owner uuid not null references auth.users, name text not null check(length(name) between 1 and 60), code text not null unique default upper(substr(replace(gen_random_uuid()::text,'-',''),1,10)));
create table public.league_members(league_id uuid references public.leagues on delete cascade, player_id uuid references auth.users, primary key(league_id,player_id));
alter table public.profiles enable row level security;
alter table public.rounds enable row level security;
alter table public.leagues enable row level security;
alter table public.league_members enable row level security;
create policy profiles_read on public.profiles for select to authenticated using(true);
create policy own_round_read on public.rounds for select to authenticated using(player_id=auth.uid());
-- No client writes to rounds or profiles: validation function owns all writes.
create policy leagues_read on public.leagues for select to authenticated using(owner=auth.uid() or exists(select 1 from public.league_members m where m.league_id=id and m.player_id=auth.uid()));
create policy leagues_insert on public.leagues for insert to authenticated with check(owner=auth.uid());
create policy members_read on public.league_members for select to authenticated using(player_id=auth.uid());
create policy owner_join on public.league_members for insert to authenticated with check(player_id=auth.uid() and exists(select 1 from public.leagues l where l.id=league_id and l.owner=auth.uid()));
create function public.join_league(invite_code text) returns uuid language plpgsql security definer set search_path=public as $$ declare lid uuid; begin if auth.uid() is null then raise exception 'Player required'; end if; select id into lid from leagues where code=upper(invite_code); if lid is null then raise exception 'Invite code not found'; end if; insert into league_members values(lid,auth.uid()) on conflict do nothing; return lid; end; $$;
create function public.rankings(period text,league_filter uuid default null) returns table(player_id uuid,username text,rounds bigint,total bigint) language sql security definer set search_path=public as $$
select r.player_id,p.username,count(*) rounds,sum(r.total) total from rounds r join profiles p on p.id=r.player_id where r.done and r.day>=case when period='weekly' then date_trunc('week',timezone('America/New_York',now()))::date when period='monthly' then date_trunc('month',timezone('America/New_York',now()))::date else timezone('America/New_York',now())::date end and r.day<=timezone('America/New_York',now())::date and (period<>'friends' or (league_filter is not null and exists(select 1 from league_members me where me.league_id=league_filter and me.player_id=auth.uid()) and exists(select 1 from league_members m where m.league_id=league_filter and m.player_id=r.player_id))) group by r.player_id,p.username order by sum(r.total),sum(case when r.used then 1 else 0 end),min(r.updated_at) limit 100;
$$;
revoke all on function public.join_league(text) from public,anon;
revoke all on function public.rankings(text,uuid) from public,anon;
grant execute on function public.join_league(text) to authenticated;
grant execute on function public.rankings(text,uuid) to authenticated;
