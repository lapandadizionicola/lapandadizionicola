-- OPZIONALE: inserisce le aziende con cui collabori (con i loghi già nel sito).
-- Eseguilo UNA volta, dopo supabase-panda.sql. Puoi modificarle poi dall'area staff > Collaborazioni.
insert into public.partners (name, status) select v.n,'attiva' from (values ('Cuglia Ferramenti'),('Rialzi4x4'),('Evo Gear'),('PZR')) v(n)
 where not exists (select 1 from public.partners p where p.name=v.n);
insert into public.collabs (partner_id, name, logo_path, summary, published, sort)
select p.id, p.name, v.logo, v.txt, true, v.s from public.partners p
join (values
 ('Cuglia Ferramenti','img/logo-cuglia.svg','Ferramenta e materiali per i lavori sulla Panda.',1),
 ('Rialzi4x4','img/logo-rialzi4x4.png','Kit e componenti per rialzare e preparare la Panda 4x4.',2),
 ('Evo Gear','img/logo-evogear.png','Accessori e attrezzatura per l''avventura offroad.',3),
 ('PZR','','Strumentazione montata in plancia sulla Panda.',4)) v(n,logo,txt,s) on v.n=p.name
where not exists (select 1 from public.collabs c where c.partner_id=p.id);
