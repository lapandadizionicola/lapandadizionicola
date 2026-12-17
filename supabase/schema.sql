
-- Esegui tutto nel Supabase SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text,
 role text not null default 'staff' check (role in ('owner','staff')),
 created_at timestamptz not null default now()
);
create or replace function public.is_staff()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role in ('owner','staff')); $$;
create or replace function public.is_owner()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='owner'); $$;

create table if not exists public.news (
 id uuid primary key default gen_random_uuid(), title text not null, excerpt text, content text,
 cover_url text, published boolean not null default false, published_at timestamptz default now(),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.collaborators (
 id uuid primary key default gen_random_uuid(), name text not null, kind text, description text,
 logo_url text, website_url text, sort_order integer not null default 0,
 published boolean not null default true, created_at timestamptz not null default now()
);
create table if not exists public.tiktok_videos (
 id uuid primary key default gen_random_uuid(), title text, url text not null, description text,
 sort_order integer not null default 0, published boolean not null default true,
 created_at timestamptz not null default now()
);
create table if not exists public.team_members (
 id uuid primary key default gen_random_uuid(), name text not null, role text, bio text,
 photo_url text, sort_order integer not null default 0, published boolean not null default true,
 created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
alter table public.news enable row level security;
alter table public.collaborators enable row level security;
alter table public.tiktok_videos enable row level security;
alter table public.team_members enable row level security;

-- Lettura profilo proprio; i ruoli non sono modificabili da staff.
create policy "profile read self or owner" on public.profiles for select to authenticated using (id=auth.uid() or public.is_owner());
create policy "owner manage profiles" on public.profiles for all to authenticated using (public.is_owner()) with check (public.is_owner());

-- Pubblico legge solo contenuti pubblicati; staff può gestire tutti i contenuti.
create policy "public read published news" on public.news for select to anon,authenticated using (published or public.is_staff());
create policy "staff manage news" on public.news for all to authenticated using (public.is_staff()) with check (public.is_staff());
create policy "public read published collaborators" on public.collaborators for select to anon,authenticated using (published or public.is_staff());
create policy "staff manage collaborators" on public.collaborators for all to authenticated using (public.is_staff()) with check (public.is_staff());
create policy "public read published tiktok" on public.tiktok_videos for select to anon,authenticated using (published or public.is_staff());
create policy "staff manage tiktok" on public.tiktok_videos for all to authenticated using (public.is_staff()) with check (public.is_staff());
create policy "public read published team" on public.team_members for select to anon,authenticated using (published or public.is_staff());
create policy "staff manage team" on public.team_members for all to authenticated using (public.is_staff()) with check (public.is_staff());

-- Storage: bucket pubblico per foto/loghi; upload consentito solo allo staff.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('panda-media','panda-media',true,10485760,array['image/jpeg','image/png','image/webp','image/svg+xml'])
on conflict(id) do nothing;
create policy "public view panda media" on storage.objects for select to anon,authenticated using (bucket_id='panda-media');
create policy "staff upload panda media" on storage.objects for insert to authenticated with check (bucket_id='panda-media' and public.is_staff());
create policy "staff update panda media" on storage.objects for update to authenticated using (bucket_id='panda-media' and public.is_staff()) with check (bucket_id='panda-media' and public.is_staff());
create policy "staff delete panda media" on storage.objects for delete to authenticated using (bucket_id='panda-media' and public.is_staff());

-- DOPO aver creato il primo utente da Authentication > Users, esegui sostituendo UUID e nome:
-- insert into public.profiles(id,display_name,role) values('UUID-UTENTE','Amministratore','owner');
-- Per invitare altro staff: Authentication > Users > Invite user, poi:
-- insert into public.profiles(id,display_name,role) values('UUID-NUOVO-UTENTE','Nome collaboratore','staff');
