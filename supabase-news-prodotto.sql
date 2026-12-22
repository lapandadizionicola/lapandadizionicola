-- Esegui UNA volta in Supabase > SQL Editor PRIMA di caricare il nuovo sito (si può rilanciare senza danni).
alter table public.news
  add column if not exists product text,
  add column if not exists maker text,
  add column if not exists price text;
alter table public.partner_products
  add column if not exists image_path text,
  add column if not exists price text,
  add column if not exists headline text;
notify pgrst, 'reload schema';
