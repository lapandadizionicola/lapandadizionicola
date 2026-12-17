-- Esegui tutto in Supabase > SQL Editor (una volta sola)
create table public.staff (user_id uuid primary key references auth.users on delete cascade);
create function public.is_staff() returns boolean language sql security definer set search_path='' stable
as $$ select exists(select 1 from public.staff where user_id = auth.uid()) $$;

create table public.notizie (id bigint generated always as identity primary key,
  titolo text not null, testo text not null, immagine text, pubblicato boolean not null default true, creato timestamptz not null default now());
create table public.collaboratori (id bigint generated always as identity primary key,
  nome text not null, descrizione text not null, prodotto text, logo text, link text, pubblicato boolean not null default true, creato timestamptz not null default now());
create table public.video (id bigint generated always as identity primary key,
  titolo text not null, url text not null check (url ~ '^https://(www\.)?tiktok\.com/.+/video/[0-9]+'), pubblicato boolean not null default true, creato timestamptz not null default now());
create table public.modifiche (id bigint generated always as identity primary key,
  titolo text not null, descrizione text not null, immagine text, link text, pubblicato boolean not null default true, creato timestamptz not null default now());
create table public.messaggi (id bigint generated always as identity primary key,
  nome text not null check (char_length(nome) between 1 and 80),
  email text not null check (char_length(email) between 5 and 120),
  messaggio text not null check (char_length(messaggio) between 1 and 2000), creato timestamptz not null default now());

alter table public.staff enable row level security;
do $$ declare t text; begin
  foreach t in array array['notizie','collaboratori','video','modifiche'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy leggi on public.%I for select using (pubblicato or public.is_staff())', t);
    execute format('create policy gestisci on public.%I for all to authenticated using (public.is_staff()) with check (public.is_staff())', t);
    execute format('grant select on public.%I to anon, authenticated', t);
    execute format('grant insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;

alter table public.messaggi enable row level security;
create policy invia on public.messaggi for insert to anon, authenticated with check (true);
create policy leggi on public.messaggi for select to authenticated using (public.is_staff());
create policy elimina on public.messaggi for delete to authenticated using (public.is_staff());
grant insert on public.messaggi to anon, authenticated;
grant select, delete on public.messaggi to authenticated;

insert into storage.buckets (id, name, public) values ('media','media',true);
create policy staff_media on storage.objects for all to authenticated
  using (bucket_id='media' and public.is_staff()) with check (bucket_id='media' and public.is_staff());

-- Dopo aver creato l'utente in Authentication > Users, abilitalo:
-- insert into public.staff select id from auth.users where email = 'TUA@EMAIL';
