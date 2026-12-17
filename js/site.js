
(() => {
 const $=(s,r=document)=>r.querySelector(s), $$=(s,r=document)=>[...r.querySelectorAll(s)];
 const toggle=$('.nav-toggle'), nav=$('#main-nav');
 toggle?.addEventListener('click',()=>nav?.classList.toggle('open'));
 const cfg=window.PANDA_CONFIG||{};
 if(!cfg.supabaseUrl||cfg.supabaseUrl.includes('TUO-PROGETTO')||!cfg.supabaseAnonKey||!window.supabase)return;
 const db=window.supabase.createClient(cfg.supabaseUrl,cfg.supabaseAnonKey);
 const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
 const date=s=>s?new Date(s).toLocaleDateString('it-IT',{day:'2-digit',month:'long',year:'numeric'}):'';
 async function load(){
  const news=$('#latest-news');
  if(news){const {data}=await db.from('news').select('*').eq('published',true).order('published_at',{ascending:false}).limit(3);if(data?.length)news.innerHTML=data.map(n=>`<article class="card"><div class="card-body"><span class="news-date">${date(n.published_at)}</span><h3>${esc(n.title)}</h3><p>${esc(n.excerpt||n.content||'')}</p></div></article>`).join('');}
  const partners=$('#partner-list');
  if(partners){const {data}=await db.from('collaborators').select('*').eq('published',true).order('sort_order');if(data?.length)partners.innerHTML=data.map(p=>`<a class="card" href="collaborazioni.html"><div class="card-body"><div class="partner-row">${p.logo_url?`<img class="partner-logo" src="${esc(p.logo_url)}" alt="">`:`<span class="partner-mark">${esc((p.name||'P').slice(0,1))}</span>`}<div><span class="tag">${esc(p.kind||'Partner')}</span><h3>${esc(p.name)}</h3></div></div><p>${esc(p.description||'')}</p></div></a>`).join('');}
  const videos=$('#tiktok-list');
  if(videos){const {data}=await db.from('tiktok_videos').select('*').eq('published',true).order('sort_order').limit(6);if(data?.length)videos.innerHTML=data.map(v=>`<article class="card"><div class="card-body"><span class="tag">TikTok</span><h3>${esc(v.title||'Video della Panda')}</h3><p>${esc(v.description||'')}</p><p style="margin-top:15px"><a class="btn darkbtn" href="${esc(v.url)}" target="_blank" rel="noopener">Guarda il video ↗</a></p></div></article>`).join('');}
  const updates=$('#news-list');
  if(updates){const {data}=await db.from('news').select('*').eq('published',true).order('published_at',{ascending:false});if(data?.length)updates.innerHTML=data.map(n=>`<article class="card"><div class="card-body"><span class="news-date">${date(n.published_at)}</span><h3>${esc(n.title)}</h3><p>${esc(n.content||n.excerpt||'')}</p></div></article>`).join('');}
 }
 load().catch(e=>console.warn('Contenuti Supabase non caricati:',e.message));
})();
