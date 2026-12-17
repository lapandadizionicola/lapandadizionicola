# La Panda di Zio Nicola — sito + Supabase

## Cosa trovi
- Sito responsive rinnovato (home, storia, modifiche, gallery, collaborazioni, contatti e notizie).
- Area staff in `/staff/` con login Supabase e gestione CRUD di notizie, collaboratori, video TikTok e membri del team.
- Database PostgreSQL Supabase con Row Level Security (RLS) e bucket Storage `panda-media`.
- I file immagine citati nel sito mantengono gli stessi nomi e percorsi (`TuleS-ottimizzata.jpg`, `imm/...`).

## 1. Prepara i file originali
Copia nella root del progetto `TuleS-ottimizzata.jpg` e la cartella `imm/` con tutti i file originali. I file multimediali non erano inclusi tra gli allegati ricevuti, quindi non sono duplicati in questo pacchetto. Non rinominare i file.

## 2. Crea Supabase
1. Crea un progetto su https://supabase.com/dashboard.
2. Apri SQL Editor e incolla/esegui `supabase/schema.sql`.
3. Vai in Project Settings > API e copia Project URL e `anon`/publishable key.
4. Inseriscili in `js/config.js`. Questa chiave è pubblica per definizione: la sicurezza è affidata alle policy RLS. **Non inserire mai `service_role` nel browser o su Git.**

## 3. Crea il primo amministratore
1. In Authentication > Users crea/invita il tuo utente.
2. Copia il suo UUID.
3. Nel SQL Editor esegui, sostituendo i valori:
   `insert into public.profiles(id,display_name,role) values('UUID-UTENTE','Amministratore','owner');`
4. Per ogni collaboratore staff: invitalo da Authentication > Users e aggiungi il suo UUID in `profiles` con ruolo `staff`.
5. L'area staff è `https://TUO-DOMINIO/staff/`. L'accesso è tramite email e password.

La registrazione pubblica non è prevista: crea gli utenti solo da Supabase Dashboard. I membri staff gestiscono i contenuti ma non possono promuovere altri utenti.

## 4. Collega Vercel
1. Carica la cartella progetto su GitHub (inclusi `index.html`, `css`, `js`, `staff`, `supabase`).
2. In https://vercel.com/new importa il repository.
3. Framework Preset: **Other**; Build Command vuoto; Output Directory `.`.
4. Deploy. Il sito è statico, non richiede build.
5. Se usi un dominio personalizzato, aggiungilo in Vercel > Settings > Domains.
6. Aggiorna Supabase > Authentication > URL Configuration: Site URL = dominio Vercel; aggiungi tra i Redirect URLs `https://TUO-DOMINIO/**` e `http://localhost:3000/**` se usi test locale.

`vercel.json` contiene fallback puliti e header di sicurezza base.

## 5. Pubblica contenuti
- Apri `/staff/`, accedi.
- Notizie: titolo, sommario, testo, data, pubblicazione.
- Collaboratori: nome, descrizione, logo URL, sito, ordine e visibilità.
- Video TikTok: incolla il link pubblico completo del singolo video (es. `https://www.tiktok.com/@account/video/ID`). Il sito apre TikTok in una nuova scheda: non dipende da scraping o API non ufficiali.
- Team: aggiungi nome, ruolo, bio e foto.
- Per immagini nuove caricale nel bucket `panda-media` da Supabase Storage e usa il Public URL nel campo URL.

## Note importanti / prossimi miglioramenti
- Il pannello gestisce i link TikTok, non importa automaticamente il feed: l'API ufficiale TikTok richiede un'app e autorizzazioni specifiche. Inserire i link manualmente è più affidabile.
- Prima della pubblicazione controlla privacy/cookie policy, eventuali liberatorie per foto/video e informative per i moduli di contatto. Non ho aggiunto un modulo che raccoglie dati personali.
- Per rendere i video TikTok incorporati inline, si può aggiungere successivamente un blocco embed ufficiale con caricamento su richiesta.
- Le immagini originali non sono state rinominate; se un file non è presente nella cartella pubblicata, il browser non potrà visualizzarlo.
