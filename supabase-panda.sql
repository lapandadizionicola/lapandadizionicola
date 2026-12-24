-- =====================================================================
-- LA PANDA DI ZIO NICOLA | Database Supabase (progetto SEPARATO da Officina Roma)
-- Esegui UNA volta in Supabase > SQL Editor. Si può rilanciare senza danni.
-- =====================================================================
create extension if not exists pgcrypto;

-- PROTEZIONE: se nel progetto esistono già tabelle con questi nomi ma di un altro sito
-- (colonne diverse), vengono rinominate in <nome>_vecchia. Nessun dato viene cancellato.
do $$
declare r record; n text;
begin
  for r in select * from (values
    ('profiles', array['id','email','full_name','role','status','sections','created_at']),
    ('site_settings', array['id','data','updated_at']),
    ('private_settings', array['key','value','updated_at']),
    ('videos', array['id','title','description','hashtags','tiktok_url','tiktok_id','category','thumb_path','status','published','publish_at','featured','views','likes','comments','posted_on','script','shoot_on','checklist','created_by','created_at','updated_at']),
    ('news', array['id','title','body','category','image_path','published','publish_at','created_by','created_at','updated_at']),
    ('partners', array['id','name','website','contact_name','email','phone','status','deal_value','payment_status','invoice_due','deliver_due','started_on','ended_on','private_notes','created_at','updated_at']),
    ('collabs', array['id','partner_id','name','logo_path','website','summary','products','review','active','published','sort','created_at','updated_at']),
    ('partner_contacts', array['id','partner_id','at','kind','note','created_at']),
    ('partner_products', array['id','partner_id','name','received_on','review_due','reviewed','notes','created_at']),
    ('discount_codes', array['id','partner_id','code','description','expires_on','active','public','created_at']),
    ('garage_entries', array['id','done_on','km','kind','title','component','cost','notes','before_path','after_path','public','created_at']),
    ('garage_deadlines', array['id','kind','title','due_on','due_km','done','created_at']),
    ('outings', array['id','title','outing_on','place','body','rally','photos','published','publish_at','created_at','updated_at']),
    ('media', array['id','bucket','path','name','folder','mime','size','created_by','created_at']),
    ('contact_messages', array['id','created_at','company','name','email','phone','subject','message','status','note']),
    ('community_items', array['id','kind','author','body','status','created_at']),
    ('social_posts', array['id','planned_on','platform','title','caption','hashtags','status','video_id','link','created_at']),
    ('caption_library', array['id','kind','title','body','created_at']),
    ('stats_snapshots', array['id','taken_on','followers','views','likes','comments','shares','note','created_at']),
    ('finance_entries', array['id','entry_on','kind','category','amount','description','partner_id','created_at']),
    ('audit_log', array['id','at','user_id','user_name','action','entity','entity_id','label'])
  ) as t(tab, cols) loop
    if to_regclass('public.'||r.tab) is not null and exists (
      select 1 from unnest(r.cols) c where not exists (
        select 1 from information_schema.columns where table_schema='public' and table_name=r.tab and column_name=c)) then
      n := r.tab||'_vecchia';
      if to_regclass('public.'||n) is not null then n := n||'_'||to_char(now(),'HH24MISS'); end if;
      execute format('alter table public.%I rename to %I', r.tab, n);
    end if;
  end loop;
end $$;

-- ---------- PROFILI E PERMESSI ----------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  full_name text not null default '',
  role text not null default 'collaboratore' check (role in ('admin','editor','collaboratore')),
  status text not null default 'pending' check (status in ('pending','active','rejected')),
  sections text[] not null default '{}',
  created_at timestamptz not null default now()
);
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id, email, full_name)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'full_name', ''))
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

create or replace function public.is_active() returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and status = 'active') $$;
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and status = 'active' and role = 'admin') $$;
create or replace function public.has_section(s text) returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and status = 'active' and (role = 'admin' or s = any(sections))) $$;
create or replace function public.pub_ok(p boolean, at timestamptz) returns boolean language sql stable as $$
  select coalesce(p, false) and (at is null or at <= now()) $$;

-- ---------- TABELLE ----------
create table if not exists public.site_settings (id int primary key default 1 check (id = 1), data jsonb not null default '{}'::jsonb, updated_at timestamptz not null default now());
insert into public.site_settings(id, data) values (1, '{}'::jsonb) on conflict do nothing;
create table if not exists public.private_settings (key text primary key, value jsonb not null default '{}'::jsonb, updated_at timestamptz not null default now());

create table if not exists public.videos (
  id uuid primary key default gen_random_uuid(),
  title text not null, description text, hashtags text,
  tiktok_url text, tiktok_id text, category text not null default 'Modifiche Panda',
  thumb_path text, status text not null default 'idea',
  published boolean not null default false, publish_at timestamptz, featured boolean not null default false,
  views int, likes int, comments int, posted_on date,
  script text, shoot_on date, checklist jsonb not null default '{}'::jsonb,
  created_by uuid, created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table if not exists public.news (
  id uuid primary key default gen_random_uuid(),
  title text not null, body text, category text not null default 'Aggiornamenti', image_path text,
  published boolean not null default false, publish_at timestamptz,
  created_by uuid, created_at timestamptz not null default now(), updated_at timestamptz not null default now());
alter table public.news add column if not exists product text, add column if not exists maker text, add column if not exists price text;
create table if not exists public.partners (
  id uuid primary key default gen_random_uuid(),
  name text not null, website text, contact_name text, email text, phone text,
  status text not null default 'contatto', deal_value numeric(12,2), payment_status text not null default 'nessuno',
  invoice_due date, deliver_due date, started_on date, ended_on date, private_notes text, deal_type text not null default 'omaggio',
  created_at timestamptz not null default now(), updated_at timestamptz not null default now());
alter table public.partners add column if not exists deal_type text not null default 'omaggio';
create table if not exists public.collabs (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid references public.partners(id) on delete cascade,
  name text not null, logo_path text, website text, summary text, products text, review text,
  active boolean not null default true, published boolean not null default false, sort int not null default 0,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table if not exists public.partner_contacts (
  id uuid primary key default gen_random_uuid(), partner_id uuid not null references public.partners(id) on delete cascade,
  at timestamptz not null default now(), kind text not null default 'messaggio', note text not null, created_at timestamptz not null default now());
create table if not exists public.partner_products (
  id uuid primary key default gen_random_uuid(), partner_id uuid not null references public.partners(id) on delete cascade,
  name text not null, received_on date, review_due date, reviewed boolean not null default false, notes text, status text not null default 'ricevuto', created_at timestamptz not null default now());
alter table public.partner_products add column if not exists status text not null default 'ricevuto';
alter table public.partner_products add column if not exists image_path text, add column if not exists price text, add column if not exists headline text;
create table if not exists public.discount_codes (
  id uuid primary key default gen_random_uuid(), partner_id uuid references public.partners(id) on delete cascade,
  code text not null, description text, expires_on date, active boolean not null default true, public boolean not null default true,
  created_at timestamptz not null default now());
create table if not exists public.garage_entries (
  id uuid primary key default gen_random_uuid(),
  done_on date not null default current_date, km int, kind text not null default 'meccanica',
  title text not null, component text, cost numeric(12,2) not null default 0, notes text,
  before_path text, after_path text, public boolean not null default false,
  created_at timestamptz not null default now());
create table if not exists public.garage_deadlines (
  id uuid primary key default gen_random_uuid(), kind text not null default 'altro', title text not null,
  due_on date, due_km int, done boolean not null default false, created_at timestamptz not null default now());
create table if not exists public.outings (
  id uuid primary key default gen_random_uuid(),
  title text not null, outing_on date not null default current_date, place text, body text, rally boolean not null default false,
  photos text[] not null default '{}', published boolean not null default false, publish_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table if not exists public.media (
  id uuid primary key default gen_random_uuid(), bucket text not null default 'panda-public', path text not null unique,
  name text, folder text not null default 'Generale', mime text, size bigint, created_by uuid, created_at timestamptz not null default now());
create table if not exists public.contact_messages (
  id uuid primary key default gen_random_uuid(), created_at timestamptz not null default now(),
  company text, name text not null, email text not null, phone text, subject text, message text not null,
  status text not null default 'nuova', note text);
create table if not exists public.community_items (
  id uuid primary key default gen_random_uuid(), kind text not null default 'suggerimento', author text, body text not null,
  status text not null default 'nuovo', created_at timestamptz not null default now());
create table if not exists public.social_posts (
  id uuid primary key default gen_random_uuid(), planned_on date not null default current_date, platform text not null default 'TikTok',
  title text not null, caption text, hashtags text, status text not null default 'pianificato', video_id uuid references public.videos(id) on delete set null,
  link text, created_at timestamptz not null default now());
create table if not exists public.caption_library (
  id uuid primary key default gen_random_uuid(), kind text not null default 'caption', title text not null, body text not null, created_at timestamptz not null default now());
create table if not exists public.stats_snapshots (
  id uuid primary key default gen_random_uuid(), taken_on date not null unique default current_date,
  followers int, views bigint, likes bigint, comments bigint, shares bigint, note text, created_at timestamptz not null default now());
create table if not exists public.finance_entries (
  id uuid primary key default gen_random_uuid(), entry_on date not null default current_date, kind text not null default 'spesa',
  category text not null default 'panda', amount numeric(12,2) not null check (amount > 0), description text, partner_id uuid references public.partners(id) on delete set null,
  created_at timestamptz not null default now());
create table if not exists public.audit_log (
  id uuid primary key default gen_random_uuid(), at timestamptz not null default now(), user_id uuid, user_name text,
  action text, entity text, entity_id text, label text);

-- colonne aggiunte nelle versioni successive (sicuro rilanciare)
alter table public.videos add column if not exists shoot_on date;
alter table public.videos add column if not exists featured boolean not null default false;

-- vincoli sui valori
alter table public.videos drop constraint if exists videos_status_chk;
alter table public.videos add constraint videos_status_chk check (status in ('idea','copione','riprese','montaggio','pronto','pubblicato'));
alter table public.partners drop constraint if exists partners_status_chk;
alter table public.partners add constraint partners_status_chk check (status in ('contatto','trattativa','attiva','conclusa','rifiutata'));
alter table public.partners drop constraint if exists partners_pay_chk;
alter table public.partners add constraint partners_pay_chk check (payment_status in ('nessuno','da_fatturare','fatturata','incassata'));
alter table public.finance_entries drop constraint if exists fin_kind_chk;
alter table public.finance_entries add constraint fin_kind_chk check (kind in ('entrata','spesa'));
alter table public.contact_messages drop constraint if exists cm_len_chk;
alter table public.contact_messages add constraint cm_len_chk check (
  char_length(name) between 2 and 80 and char_length(email) between 5 and 120 and position('@' in email) > 1
  and char_length(message) between 5 and 2000 and char_length(coalesce(company,'')) <= 120
  and char_length(coalesce(phone,'')) <= 40 and char_length(coalesce(subject,'')) <= 160);
create index if not exists videos_pub_idx on public.videos(published, posted_on desc);
create index if not exists news_pub_idx on public.news(published, created_at desc);
create index if not exists cm_status_idx on public.contact_messages(status, created_at desc);

-- ---------- REGISTRO MODIFICHE ----------
create or replace function public.audit_row() returns trigger language plpgsql security definer set search_path = public as $$
declare r record; j jsonb; nm text;
begin
  r := case when tg_op = 'DELETE' then old else new end;
  if auth.uid() is null then return r; end if;
  j := to_jsonb(r);
  select coalesce(nullif(full_name,''), email) into nm from public.profiles where id = auth.uid();
  insert into public.audit_log(user_id, user_name, action, entity, entity_id, label)
  values (auth.uid(), coalesce(nm,'sistema'), tg_op, tg_table_name, j->>'id', coalesce(j->>'title', j->>'name', j->>'email', j->>'code', j->>'description'));
  return r;
end $$;
do $$ declare t text; begin
  foreach t in array array['videos','news','partners','collabs','garage_entries','outings','finance_entries','profiles','media','social_posts','discount_codes','site_settings','private_settings'] loop
    execute format('drop trigger if exists audit_%1$s on public.%1$I', t);
    execute format('create trigger audit_%1$s after insert or update or delete on public.%1$I for each row execute function public.audit_row()', t);
  end loop;
end $$;

-- ---------- SICUREZZA (RLS) ----------
do $$ declare t text; begin
  foreach t in array array['profiles','site_settings','private_settings','videos','news','partners','collabs','partner_contacts','partner_products','discount_codes','garage_entries','garage_deadlines','outings','media','contact_messages','community_items','social_posts','caption_library','stats_snapshots','finance_entries','audit_log'] loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- profili
drop policy if exists "profilo: leggi il tuo" on public.profiles;
create policy "profilo: leggi il tuo" on public.profiles for select to authenticated using (id = auth.uid() or public.is_admin());
drop policy if exists "profilo: admin modifica" on public.profiles;
create policy "profilo: admin modifica" on public.profiles for update to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "profilo: admin elimina" on public.profiles;
create policy "profilo: admin elimina" on public.profiles for delete to authenticated using (public.is_admin() and id <> auth.uid());
-- impostazioni
drop policy if exists "sito: lettura pubblica" on public.site_settings;
create policy "sito: lettura pubblica" on public.site_settings for select to anon, authenticated using (true);
drop policy if exists "sito: admin scrive" on public.site_settings;
create policy "sito: admin scrive" on public.site_settings for all to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "privato: admin" on public.private_settings;
create policy "privato: admin" on public.private_settings for all to authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists "privato: staff legge il webhook" on public.private_settings;
create policy "privato: staff legge il webhook" on public.private_settings for select to authenticated using (public.is_active() and key = 'discord_webhook');
-- contenuti pubblici + gestione per sezione
drop policy if exists "video: pubblico" on public.videos;
create policy "video: pubblico" on public.videos for select to anon, authenticated using (public.pub_ok(published, publish_at));
drop policy if exists "video: staff" on public.videos;
create policy "video: staff" on public.videos for all to authenticated using (public.has_section('video')) with check (public.has_section('video'));
drop policy if exists "news: pubblico" on public.news;
create policy "news: pubblico" on public.news for select to anon, authenticated using (public.pub_ok(published, publish_at));
drop policy if exists "news: staff" on public.news;
create policy "news: staff" on public.news for all to authenticated using (public.has_section('news')) with check (public.has_section('news'));
drop policy if exists "collab: pubblico" on public.collabs;
create policy "collab: pubblico" on public.collabs for select to anon, authenticated using (published = true);
drop policy if exists "collab: staff" on public.collabs;
create policy "collab: staff" on public.collabs for all to authenticated using (public.has_section('collab')) with check (public.has_section('collab'));
drop policy if exists "codici: pubblico" on public.discount_codes;
create policy "codici: pubblico" on public.discount_codes for select to anon, authenticated
  using (public = true and active = true and (expires_on is null or expires_on >= current_date) and exists (select 1 from public.collabs c where c.partner_id = discount_codes.partner_id and c.published = true));
drop policy if exists "codici: staff" on public.discount_codes;
create policy "codici: staff" on public.discount_codes for all to authenticated using (public.has_section('collab')) with check (public.has_section('collab'));
drop policy if exists "uscite: pubblico" on public.outings;
create policy "uscite: pubblico" on public.outings for select to anon, authenticated using (public.pub_ok(published, publish_at));
drop policy if exists "uscite: staff" on public.outings;
create policy "uscite: staff" on public.outings for all to authenticated using (public.has_section('offroad')) with check (public.has_section('offroad'));
drop policy if exists "garage: pubblico" on public.garage_entries;
create policy "garage: pubblico" on public.garage_entries for select to anon, authenticated using (public = true);
drop policy if exists "garage: staff" on public.garage_entries;
create policy "garage: staff" on public.garage_entries for all to authenticated using (public.has_section('garage')) with check (public.has_section('garage'));
drop policy if exists "scadenze: staff" on public.garage_deadlines;
create policy "scadenze: staff" on public.garage_deadlines for all to authenticated using (public.has_section('garage')) with check (public.has_section('garage'));
-- CRM (solo staff, mai pubblico)
drop policy if exists "partner: staff" on public.partners;
create policy "partner: staff" on public.partners for all to authenticated using (public.has_section('collab')) with check (public.has_section('collab'));
drop policy if exists "contatti partner: staff" on public.partner_contacts;
create policy "contatti partner: staff" on public.partner_contacts for all to authenticated using (public.has_section('collab')) with check (public.has_section('collab'));
drop policy if exists "prodotti partner: staff" on public.partner_products;
create policy "prodotti partner: staff" on public.partner_products for all to authenticated using (public.has_section('collab')) with check (public.has_section('collab'));
-- media, community, social, statistiche, economia
drop policy if exists "media: staff" on public.media;
create policy "media: staff" on public.media for all to authenticated using (public.has_section('media') or public.has_section('video') or public.has_section('news') or public.has_section('garage') or public.has_section('offroad') or public.has_section('collab')) with check (public.has_section('media') or public.has_section('video') or public.has_section('news') or public.has_section('garage') or public.has_section('offroad') or public.has_section('collab'));
drop policy if exists "community: staff" on public.community_items;
create policy "community: staff" on public.community_items for all to authenticated using (public.has_section('community')) with check (public.has_section('community'));
drop policy if exists "social: staff" on public.social_posts;
create policy "social: staff" on public.social_posts for all to authenticated using (public.has_section('social')) with check (public.has_section('social'));
drop policy if exists "libreria: staff" on public.caption_library;
create policy "libreria: staff" on public.caption_library for all to authenticated using (public.has_section('social')) with check (public.has_section('social'));
drop policy if exists "statistiche: staff" on public.stats_snapshots;
create policy "statistiche: staff" on public.stats_snapshots for all to authenticated using (public.has_section('stats')) with check (public.has_section('stats'));
drop policy if exists "economia: staff" on public.finance_entries;
create policy "economia: staff" on public.finance_entries for all to authenticated using (public.has_section('economia')) with check (public.has_section('economia'));
-- modulo contatti: il pubblico può SOLO inviare, mai leggere
drop policy if exists "contatti: invio pubblico" on public.contact_messages;
create policy "contatti: invio pubblico" on public.contact_messages for insert to anon, authenticated with check (status = 'nuova' and note is null);
drop policy if exists "contatti: staff legge" on public.contact_messages;
create policy "contatti: staff legge" on public.contact_messages for select to authenticated using (public.has_section('community') or public.has_section('collab'));
drop policy if exists "contatti: staff aggiorna" on public.contact_messages;
create policy "contatti: staff aggiorna" on public.contact_messages for update to authenticated using (public.has_section('community') or public.has_section('collab')) with check (public.has_section('community') or public.has_section('collab'));
drop policy if exists "contatti: staff elimina" on public.contact_messages;
create policy "contatti: staff elimina" on public.contact_messages for delete to authenticated using (public.has_section('community') or public.has_section('collab'));
-- registro
drop policy if exists "registro: admin" on public.audit_log;
create policy "registro: admin" on public.audit_log for select to authenticated using (public.is_admin());

-- ---------- PERMESSI (GRANT) ----------
grant usage on schema public to anon, authenticated, service_role;
grant select on public.site_settings, public.videos, public.news, public.collabs, public.discount_codes, public.outings, public.garage_entries to anon;
grant insert on public.contact_messages to anon;
grant select, insert, update, delete on public.profiles, public.site_settings, public.private_settings, public.videos, public.news, public.partners, public.collabs,
  public.partner_contacts, public.partner_products, public.discount_codes, public.garage_entries, public.garage_deadlines, public.outings, public.media,
  public.contact_messages, public.community_items, public.social_posts, public.caption_library, public.stats_snapshots, public.finance_entries to authenticated;
grant select on public.audit_log to authenticated;
grant all on all tables in schema public to service_role;
grant execute on function public.is_active(), public.is_admin(), public.has_section(text), public.pub_ok(boolean, timestamptz) to anon, authenticated, service_role;

-- ---------- ARCHIVIO FILE (Storage) ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('panda-public', 'panda-public', true, 15728640, array['image/jpeg','image/png','image/webp','image/gif','image/svg+xml']),
  ('panda-private', 'panda-private', false, 31457280, array['image/jpeg','image/png','image/webp','application/pdf','video/mp4'])
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;
drop policy if exists "panda file: staff" on storage.objects;
create policy "panda file: staff" on storage.objects for all to authenticated
  using (bucket_id in ('panda-public','panda-private') and public.is_active())
  with check (bucket_id in ('panda-public','panda-private') and public.is_active());
drop policy if exists "panda file: lettura pubblica immagini" on storage.objects;
create policy "panda file: lettura pubblica immagini" on storage.objects for select to anon, authenticated using (bucket_id = 'panda-public');

-- =====================================================================
-- DOPO LA REGISTRAZIONE: diventa amministratore (cambia l'email con la TUA)
--   update public.profiles set role='admin', status='active' where email='latua@email.it';
-- =====================================================================

-- ---------- CESTINO (le voci eliminate restano 30 giorni) ----------
create table if not exists public.trash (
  id uuid primary key default gen_random_uuid(),
  tbl text not null, label text, rec jsonb not null,
  deleted_by uuid, deleted_at timestamptz not null default now());
alter table public.trash enable row level security;
drop policy if exists "cestino: staff inserisce" on public.trash;
create policy "cestino: staff inserisce" on public.trash for insert to authenticated with check (public.is_active());
drop policy if exists "cestino: staff vede" on public.trash;
create policy "cestino: staff vede" on public.trash for select to authenticated using (public.is_active() and (deleted_by = auth.uid() or public.is_admin()));
drop policy if exists "cestino: gestione" on public.trash;
create policy "cestino: gestione" on public.trash for delete to authenticated using (public.is_active() and (deleted_by = auth.uid() or public.is_admin()));
revoke all on public.trash from anon;
grant select, insert, delete on public.trash to authenticated;
notify pgrst, 'reload schema';
