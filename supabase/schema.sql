-- Ultimate Kingdome : parties en ligne.
-- Une table fermée (aucune règle d'accès) ; le site passe uniquement par les 4 fonctions uk_*.
create table if not exists public.uk_games (
  code       text primary key,
  state      jsonb not null,
  v          integer not null default 1,
  owner      text not null,              -- camp qui a la main : lui seul peut envoyer un état
  blue_token uuid not null default gen_random_uuid(),
  red_token  uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.uk_games enable row level security;
revoke all on public.uk_games from anon, authenticated;

create or replace function public.uk_create(p_state jsonb, p_owner text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  abc constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  g public.uk_games; c text;
begin
  if p_owner not in ('blue', 'red') or length(p_state::text) > 60000 then raise exception 'invalide'; end if;
  delete from public.uk_games where updated_at < now() - interval '60 days';
  if (select count(*) from public.uk_games where created_at > now() - interval '1 day') >= 300 then raise exception 'limite'; end if;
  loop
    select string_agg(substr(abc, 1 + floor(random() * length(abc))::int, 1), '') into c from generate_series(1, 6);
    insert into public.uk_games (code, state, owner) values (c, p_state, p_owner) on conflict do nothing returning * into g;
    exit when found;
  end loop;
  return jsonb_build_object('code', g.code, 'token', g.blue_token, 'v', g.v);
end $$;

-- Le deuxième joueur prend la place rouge ; ensuite la partie est complète
create or replace function public.uk_join(p_code text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare t uuid := gen_random_uuid();
begin
  update public.uk_games set red_token = t, updated_at = now() where code = p_code and red_token is null;
  if found then return jsonb_build_object('camp', 'red', 'token', t); end if;
  if exists (select 1 from public.uk_games where code = p_code) then raise exception 'complete'; end if;
  raise exception 'introuvable';
end $$;

create or replace function public.uk_get(p_code text, p_token uuid, p_since integer)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare g public.uk_games;
begin
  select * into g from public.uk_games where code = p_code and p_token in (blue_token, red_token);
  if not found then raise exception 'introuvable'; end if;
  return jsonb_build_object('v', g.v, 'joined', g.red_token is not null, 'state', case when g.v > p_since then g.state end);
end $$;

-- Accepté seulement si l'envoyeur a la main et part du dernier état connu
create or replace function public.uk_push(p_code text, p_token uuid, p_v integer, p_state jsonb, p_owner text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare nv integer;
begin
  if p_owner not in ('blue', 'red', 'none') or length(p_state::text) > 60000 then raise exception 'invalide'; end if;
  update public.uk_games set state = p_state, owner = p_owner, v = v + 1, updated_at = now()
    where code = p_code and v = p_v and p_token = case owner when 'blue' then blue_token when 'red' then red_token end
    returning v into nv;
  if found then return jsonb_build_object('ok', true, 'v', nv); end if;
  if not exists (select 1 from public.uk_games where code = p_code and p_token in (blue_token, red_token)) then raise exception 'introuvable'; end if;
  return jsonb_build_object('ok', false);
end $$;

revoke execute on function public.uk_create(jsonb, text), public.uk_join(text), public.uk_get(text, uuid, integer), public.uk_push(text, uuid, integer, jsonb, text) from public;
grant execute on function public.uk_create(jsonb, text), public.uk_join(text), public.uk_get(text, uuid, integer), public.uk_push(text, uuid, integer, jsonb, text) to anon, authenticated;
