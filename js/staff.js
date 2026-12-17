(function () {
  var $ = function (id) { return document.getElementById(id); };
  var say = function (t) { $('status').textContent = t; };
  if (!window.db) return say('Configura URL e chiave in js/config.js.');
  var T = {
    notizie: ['titolo', 'testo', 'immagine'],
    video: ['titolo', 'url'],
    collaboratori: ['nome', 'descrizione', 'prodotto', 'logo', 'link'],
    modifiche: ['titolo', 'descrizione', 'immagine', 'link'],
    messaggi: []
  };
  var tab = 'notizie', editing = null;
  function el(tag, text) { var e = document.createElement(tag); if (text) e.textContent = text; return e; }
  function button(text, fn) { var b = el('button', text); b.type = 'button'; b.onclick = fn; return b; }

  function drawForm(row) {
    var f = $('edit'); editing = row ? row.id : null;
    f.replaceChildren(); f.hidden = !T[tab].length;
    if (f.hidden) return;
    f.append(el('h2', row ? 'Modifica' : 'Aggiungi a ' + tab));
    T[tab].forEach(function (k) {
      var isImg = k === 'immagine' || k === 'logo', long = k === 'testo' || k === 'descrizione';
      var l = el('label', isImg ? k + ' (file, max 2 MB)' : k), i = el(long ? 'textarea' : 'input');
      i.name = k;
      if (isImg) { i.type = 'file'; i.accept = 'image/png,image/jpeg,image/webp'; }
      else { i.value = row ? row[k] || '' : ''; i.required = k === 'titolo' || k === 'nome' || k === 'url' || long; if (k === 'url' || k === 'link') i.type = 'url'; }
      l.append(i); f.append(l);
    });
    var c = el('label', 'Visibile sul sito'), box = el('input'); box.type = 'checkbox'; box.name = 'pubblicato'; box.checked = row ? row.pubblicato : true;
    c.append(box); f.append(c, el('button', 'Salva'));
    if (row) f.append(button('Annulla', function () { drawForm(); }));
  }

  $('edit').onsubmit = async function (ev) {
    ev.preventDefault();
    var f = ev.target, data = { pubblicato: f.elements.pubblicato.checked };
    say('Salvataggio…');
    for (var k of T[tab]) {
      var i = f.elements[k];
      if (i.type !== 'file') { data[k] = i.value.trim() || null; continue; }
      var file = i.files[0]; if (!file) continue;
      if (file.size > 2e6) return say('Immagine troppo grande: massimo 2 MB.');
      var path = crypto.randomUUID() + '.' + file.type.split('/')[1];
      var up = await db.storage.from('media').upload(path, file);
      if (up.error) return say('Caricamento non riuscito: ' + up.error.message);
      data[k] = db.storage.from('media').getPublicUrl(path).data.publicUrl;
    }
    var res = editing ? await db.from(tab).update(data).eq('id', editing) : await db.from(tab).insert(data);
    if (res.error) return say('Non salvato: ' + res.error.message);
    await show(tab); say('Salvato.');
  };

  async function show(name) {
    tab = name; drawForm();
    Array.from($('tabs').children).forEach(function (b) { b.setAttribute('aria-pressed', b.textContent === name); });
    var res = await db.from(name).select('*').order('creato', { ascending: false });
    if (name !== tab) return;
    if (res.error) return say(res.error.message);
    $('rows').replaceChildren();
    if (!res.data.length) $('rows').append(el('li', 'Ancora niente qui.'));
    res.data.forEach(function (r) {
      var li = el('li');
      li.append(el('strong', (r.titolo || r.nome) + (r.pubblicato === false ? ' (nascosto)' : '')));
      if (name === 'messaggi') li.append(el('p', r.email + ': ' + r.messaggio));
      else li.append(button('Modifica', function () { drawForm(r); scrollTo(0, 0); }));
      li.append(button('Elimina', async function () {
        if (!confirm('Eliminare definitivamente?')) return;
        var d = await db.from(name).delete().eq('id', r.id);
        if (d.error) return say(d.error.message);
        show(name);
      }));
      $('rows').append(li);
    });
  }

  async function start() {
    var s = (await db.auth.getSession()).data.session;
    var ok = !!s && (await db.rpc('is_staff')).data === true;
    $('login').hidden = ok; $('dash').hidden = !ok; $('out').hidden = !s;
    if (s && !ok) say('Questo account non è abilitato come staff.');
    if (ok) show(tab);
  }
  Object.keys(T).forEach(function (n) { $('tabs').append(button(n, function () { say(''); show(n); })); });
  $('login').onsubmit = async function (ev) {
    ev.preventDefault();
    var d = new FormData(ev.target);
    var r = await db.auth.signInWithPassword({ email: d.get('email'), password: d.get('password') });
    if (r.error) return say('Email o password non corretti.');
    say(''); start();
  };
  $('out').onclick = async function () { await db.auth.signOut(); location.reload(); };
  start();
}());
