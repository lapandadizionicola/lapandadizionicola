(function () {
  if (!window.db) return;
  function el(tag, cls, text) { var e = document.createElement(tag); if (cls) e.className = cls; if (text) e.textContent = text; return e; }
  function safe(u) { return /^https:\/\//i.test(u || ''); }
  function link(u, label) { var a = el('a', 'btn btn-primary', label); a.href = u; a.target = '_blank'; a.rel = 'noopener'; return a; }
  function card(r, text) {
    var c = el('article', 'p-card'), img = r.immagine || r.logo;
    if (safe(img)) { var i = el('img'); i.src = img; i.alt = ''; i.loading = 'lazy'; c.append(i); }
    var b = el('div', 'p-body'); b.append(el('h3', '', r.titolo || r.nome), el('p', '', text));
    if (r.prodotto) b.append(el('p', 'p-meta', r.prodotto));
    if (safe(r.link)) b.append(link(r.link, 'Apri il link'));
    c.append(b); return c;
  }
  function video(r) {
    var c = el('article', 'p-card p-video'), id = r.url.match(/video\/(\d+)/)[1];
    var btn = el('button', 'p-play', '▶ Guarda'); btn.type = 'button';
    btn.onclick = function () { var f = el('iframe'); f.src = 'https://www.tiktok.com/player/v1/' + id; f.title = r.titolo; f.allow = 'fullscreen'; btn.replaceWith(f); };
    var b = el('div', 'p-body'); b.append(el('h3', '', r.titolo)); c.append(btn, b); return c;
  }
  async function list(table, box, title, make, limit) {
    if (!box) return;
    var q = db.from(table).select('*').eq('pubblicato', true).order('creato', { ascending: false });
    if (limit) q = q.limit(limit);
    var res = await q;
    if (res.error || !res.data.length) return;
    var s = el('section', 'container p-section'), g = el('div', 'p-grid');
    s.append(el('h2', 'section-title', title), g);
    res.data.forEach(function (r) { g.append(make(r)); });
    box.append(s);
  }
  var page = location.pathname.split('/').pop().replace('.html', '') || 'index';
  var main = document.querySelector('main');
  var news = function (r) { return card(r, r.testo); };
  var desc = function (r) { return card(r, r.descrizione); };
  if (page === 'index') (async function () {
    await list('notizie', main, 'Ultime dalla Panda', news, 3);
    await list('video', main, 'Gli ultimi video', video, 6);
  })();
  if (page === 'notizie') list('notizie', main, 'Tutte le notizie', news);
  if (page === 'galleria') list('video', main, 'Video da TikTok', video);
  if (page === 'collaborazioni') list('collaboratori', main, 'Nuovi compagni di strada', desc);
  if (page === 'modifiche') list('modifiche', main, 'Ultimi lavori', desc);

  var form = document.getElementById('msg-form');
  if (form) {
    form.hidden = false;
    form.onsubmit = async function (ev) {
      ev.preventDefault();
      var out = form.querySelector('output'), d = new FormData(form), btn = form.querySelector('button');
      if (d.get('sito')) return; // trappola anti-bot
      btn.disabled = true;
      var res = await db.from('messaggi').insert({ nome: d.get('nome').trim(), email: d.get('email').trim(), messaggio: d.get('messaggio').trim() });
      btn.disabled = false;
      out.textContent = res.error ? 'Messaggio non inviato. Riprova tra poco.' : 'Messaggio inviato, grazie!';
      if (!res.error) form.reset();
    };
  }
}());
