-- Portfolio: contact messages (private), visit/wave events, and public totals.

create table public.cv_messages (
  id         bigint generated always as identity primary key,
  name       text not null check (char_length(name) between 1 and 100),
  email      text not null check (char_length(email) between 3 and 200),
  message    text not null check (char_length(message) between 1 and 2000),
  created_at timestamptz not null default now()
);

create table public.cv_events (
  id         bigint generated always as identity primary key,
  kind       text not null check (kind in ('visit', 'wave')),
  created_at timestamptz not null default now()
);

create table public.cv_stats (
  kind  text primary key check (kind in ('visit', 'wave')),
  total bigint not null default 0
);
insert into public.cv_stats (kind) values ('visit'), ('wave');

alter table public.cv_messages enable row level security;
alter table public.cv_events enable row level security;
alter table public.cv_stats enable row level security;

create policy "anon can send messages" on public.cv_messages for insert to anon with check (true);
create policy "anon can add events" on public.cv_events for insert to anon with check (true);
create policy "anon can read totals" on public.cv_stats for select to anon using (true);

revoke all on public.cv_messages, public.cv_events, public.cv_stats from anon, authenticated;
grant insert on public.cv_messages to anon;
grant insert on public.cv_events to anon;
grant select on public.cv_stats to anon;

-- Keeps the totals up to date. Lives outside the public API.
create schema if not exists private;
create function private.cv_count_event() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.cv_stats set total = total + 1 where kind = new.kind;
  return new;
end;
$$;
revoke all on function private.cv_count_event() from public;

create trigger cv_events_count after insert on public.cv_events
for each row execute function private.cv_count_event();
