-- FlashBack Movies: private owner stats (anonymous counts only). NOT RUN YET.
-- Before running: replace YOUR-LONG-SECRET-CODE below with a long random code (40+ characters). Keep it private.

create table if not exists public.stat_events (
  id bigint generated always as identity primary key,
  day date not null default ((now() at time zone 'Africa/Dar_es_Salaam')::date),
  kind text not null check (kind in ('visit','add')),
  title_id bigint
);
alter table public.stat_events enable row level security;
revoke all on public.stat_events from anon, authenticated;
grant insert on public.stat_events to anon, authenticated;
create policy "Visitors can only insert" on public.stat_events
  for insert to anon, authenticated with check (true);
-- No select, update or delete policy: visitors cannot read or change anything.

create table if not exists public.owner_secret (hash text primary key);
alter table public.owner_secret enable row level security;
revoke all on public.owner_secret from anon, authenticated;
insert into public.owner_secret (hash)
  values (encode(sha256(convert_to('YOUR-LONG-SECRET-CODE','UTF8')),'hex'))
  on conflict do nothing;

create or replace function public.owner_stats(p_token text)
returns json language plpgsql security definer set search_path = public as $$
declare today date := (now() at time zone 'Africa/Dar_es_Salaam')::date;
begin
  if not exists (select 1 from owner_secret
                 where hash = encode(sha256(convert_to(coalesce(p_token,''),'UTF8')),'hex')) then
    raise exception 'denied';
  end if;
  return json_build_object(
    'visits_today',  (select count(*) from stat_events where kind='visit' and day = today),
    'visits_week',   (select count(*) from stat_events where kind='visit' and day > today - 7),
    'visits_all',    (select count(*) from stat_events where kind='visit'),
    'requests_today',(select count(*) from stat_events where kind='add' and day = today),
    'requests_week', (select count(*) from stat_events where kind='add' and day > today - 7),
    'requests_all',  (select count(*) from stat_events where kind='add'),
    'top_titles', (select coalesce(json_agg(r), '[]'::json) from (
        select t.name, count(*) as n from stat_events e join titles t on t.id = e.title_id
        where e.kind='add' group by t.name order by n desc limit 20) r)
  );
end $$;
revoke all on function public.owner_stats(text) from public;
grant execute on function public.owner_stats(text) to anon, authenticated;
