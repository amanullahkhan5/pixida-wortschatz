-- Pixida Wortschatz Challenge — database setup
-- Paste this whole file into Supabase → SQL Editor → New query → Run.

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.players (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 2 and 40),
  code_hash   text not null,
  days        int  not null default 0,
  words       int  not null default 0,
  points      int  not null default 0,
  streak      int  not null default 0,
  best        int  not null default 0,
  last_date   date,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create unique index if not exists players_name_unique on public.players (lower(name));

-- Nobody can read or change the table directly from the app.
alter table public.players enable row level security;
revoke all on public.players from anon, authenticated;

-- Public ranking: everything except the secret code.
create or replace view public.leaderboard as
  select id, name, days, words, points, streak, best, last_date from public.players;
grant select on public.leaderboard to anon, authenticated;

-- Join with a name; returns the player and a login code (shown once).
create or replace function public.register(p_name text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare v_name text := regexp_replace(trim(p_name), '\s+', ' ', 'g');
        v_code text := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8));
        v_row public.players;
begin
  if v_name is null or char_length(v_name) < 2 or char_length(v_name) > 40 then raise exception 'bad_name'; end if;
  if exists (select 1 from public.players where lower(name) = lower(v_name)) then raise exception 'name_taken'; end if;
  insert into public.players (name, code_hash) values (v_name, crypt(v_code, gen_salt('bf'))) returning * into v_row;
  return json_build_object('id', v_row.id, 'name', v_row.name, 'code', v_code, 'days', 0, 'words', 0,
                           'points', 0, 'streak', 0, 'best', 0, 'last_date', null);
end $$;

-- Continue on another phone with name + code.
create or replace function public.login(p_name text, p_code text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare v_row public.players;
begin
  select * into v_row from public.players where lower(name) = lower(trim(p_name));
  if v_row.id is null or v_row.code_hash <> crypt(upper(trim(p_code)), v_row.code_hash) then raise exception 'bad_login'; end if;
  return json_build_object('id', v_row.id, 'name', v_row.name, 'days', v_row.days, 'words', v_row.words,
                           'points', v_row.points, 'streak', v_row.streak, 'best', v_row.best, 'last_date', v_row.last_date);
end $$;

-- Finish one day. The server decides the date (Berlin time), so everyone
-- gets at most 10 new words per day and nobody can skip ahead.
create or replace function public.finish_day(p_id uuid, p_code text, p_quiz int, p_story int)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare v_row public.players;
        v_today date := (now() at time zone 'Europe/Berlin')::date;
begin
  select * into v_row from public.players where id = p_id for update;
  if v_row.id is null or v_row.code_hash <> crypt(upper(trim(p_code)), v_row.code_hash) then raise exception 'bad_login'; end if;
  if v_row.last_date = v_today then raise exception 'already_done_today'; end if;
  if v_row.days >= 50 then raise exception 'all_done'; end if;
  update public.players set
    streak     = case when v_row.last_date = v_today - 1 then v_row.streak + 1 else 1 end,
    best       = greatest(v_row.best, case when v_row.last_date = v_today - 1 then v_row.streak + 1 else 1 end),
    days       = v_row.days + 1,
    words      = (v_row.days + 1) * 10,
    points     = v_row.points + least(greatest(coalesce(p_quiz, 0), 0), 10) + least(greatest(coalesce(p_story, 0), 0), 10),
    last_date  = v_today,
    updated_at = now()
  where id = p_id returning * into v_row;
  return json_build_object('id', v_row.id, 'name', v_row.name, 'days', v_row.days, 'words', v_row.words,
                           'points', v_row.points, 'streak', v_row.streak, 'best', v_row.best, 'last_date', v_row.last_date);
end $$;

revoke all on function public.register(text), public.login(text, text), public.finish_day(uuid, text, int, int) from public;
grant execute on function public.register(text), public.login(text, text), public.finish_day(uuid, text, int, int) to anon, authenticated;
