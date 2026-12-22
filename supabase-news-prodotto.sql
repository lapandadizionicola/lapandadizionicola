-- Esegui UNA volta in Supabase > SQL Editor PRIMA di caricare il nuovo sito.
alter table public.news
  add column if not exists product text,
  add column if not exists maker text,
  add column if not exists price text;
notify pgrst, 'reload schema';
