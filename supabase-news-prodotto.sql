-- Esegui UNA volta in Supabase > SQL Editor PRIMA di caricare il nuovo sito (si può rilanciare senza danni).
alter table public.news
  add column if not exists product text,
  add column if not exists maker text,
  add column if not exists price text;
alter table public.partner_products
  add column if not exists image_path text,
  add column if not exists price text,
  add column if not exists headline text;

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
