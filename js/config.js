// Project Settings > API. Usa SOLO la chiave publishable/anon, mai la secret/service_role.
window.PANDA = { url: '', key: '' };
window.db = PANDA.url && PANDA.key && window.supabase ? supabase.createClient(PANDA.url, PANDA.key) : null;
