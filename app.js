/* NEXORA download site. Renders release data from site-data.json (see SITE-README.md).
   Without JS the page still works: the same values are baked into index.html by bake.py. */
(function () {
  'use strict';
  var root = document.documentElement;
  root.className = root.className.replace('no-js', 'js');

  /* ---------- language (default Nepali, remembered) ---------- */
  function setLang(l) {
    if (l !== 'en') l = 'ne';
    root.classList.remove('lang-ne', 'lang-en');
    root.classList.add('lang-' + l);
    root.setAttribute('lang', l === 'ne' ? 'ne' : 'en');
    try { localStorage.setItem('nx_lang', l); } catch (e) {}
    var bs = document.querySelectorAll('[data-lang]');
    for (var i = 0; i < bs.length; i++) bs[i].setAttribute('aria-pressed', bs[i].getAttribute('data-lang') === l ? 'true' : 'false');
  }
  function lang() { return root.classList.contains('lang-en') ? 'en' : 'ne'; }

  /* ---------- formatting shared with bake.py ---------- */
  function get(o, path) {
    var p = path.split('.');
    for (var i = 0; i < p.length; i++) { if (o == null) return undefined; o = o[p[i]]; }
    return o;
  }
  function isExternal(u) { return /^https?:\/\//i.test(u) && !/\.apk$/i.test(u); }
  function hostLabel(item, l) {
    if (!item) return '';
    if (item.hosted === 'site') return l === 'ne' ? '✓ यही साइटबाट डाउनलोड' : '✓ Downloads from this site';
    if (item.hosted === 'coming') return l === 'ne' ? 'नयाँ Installer तयार हुँदैछ' : 'New installer is being prepared';
    if (item.hosted === 'gofile') return l === 'ne' ? 'External download host' : 'External download host';
    var h = String(item.url).replace(/^https?:\/\//, '').split('/')[0];
    return l === 'ne' ? '✓ ' + h + ' बाट' : '✓ From ' + h;
  }
  function fmt(v, f, data, path) {
    if (v === undefined || v === null) return '';
    switch (f) {
      case 'mb': return (v / 1e6).toFixed(1) + ' MB';
      case 'v': return 'v' + v;
      case 'host-ne': case 'host-en':
        return hostLabel(get(data, path.replace(/\.hosted$/, '')), f.slice(5));
      default: return String(v);
    }
  }
  function hrefFor(v, f) {
    if (f === 'wa') return 'https://wa.me/' + String(v).replace(/\D/g, '') + '?text=' + encodeURIComponent('NEXORA support');
    if (f === 'mailto') return 'mailto:' + v;
    return String(v);
  }

  function apply(data) {
    var els = document.querySelectorAll('[data-k]');
    for (var i = 0; i < els.length; i++) {
      var k = els[i].getAttribute('data-k');
      var v = fmt(get(data, k), els[i].getAttribute('data-f'), data, k);
      if (v !== '') els[i].textContent = v;
    }
    var hs = document.querySelectorAll('[data-h]');
    for (var j = 0; j < hs.length; j++) {
      var a = hs[j], hv = get(data, a.getAttribute('data-h'));
      if (hv === undefined) continue;
      var itemPath = a.getAttribute('data-h').replace(/\.url$/, '');
      var item = get(data, itemPath);
      if (item && item.hosted === 'coming') {
        a.removeAttribute('href'); a.removeAttribute('target'); a.removeAttribute('rel'); a.removeAttribute('download');
        a.setAttribute('aria-disabled', 'true'); a.classList.add('unavailable');
        var ne = a.querySelector('.ne'), en = a.querySelector('.en');
        if (ne) ne.textContent = 'चाँडै उपलब्ध'; if (en) en.textContent = 'Coming soon';
        continue;
      }
      var href = hrefFor(hv, a.getAttribute('data-hf'));
      a.setAttribute('href', href);
      if (isExternal(href) && a.getAttribute('data-hf') !== 'mailto') {
        a.removeAttribute('download'); a.setAttribute('target', '_blank'); a.setAttribute('rel', 'noopener');
      } else if (!a.getAttribute('data-hf')) {
        a.setAttribute('download', ''); a.removeAttribute('target'); a.removeAttribute('rel');
      }
    }
    var ls = document.querySelectorAll('[data-list]');
    for (var m = 0; m < ls.length; m++) {
      var arr = get(data, ls[m].getAttribute('data-list'));
      if (!arr || !arr.length) continue;
      ls[m].textContent = '';
      for (var n = 0; n < arr.length; n++) { var li = document.createElement('li'); li.textContent = arr[n]; ls[m].appendChild(li); }
    }
    var cs = document.querySelectorAll('.host[data-k]');
    for (var c = 0; c < cs.length; c++) {
      var it = get(data, cs[c].getAttribute('data-k').replace(/\.hosted$/, ''));
      cs[c].classList.remove('site', 'ext');
      cs[c].classList.add(it && it.hosted === 'gofile' ? 'ext' : 'site'); if (it && it.hosted === 'coming') cs[c].classList.add('unavailable');
    }
  }

  /* ---------- device detection for the big button ---------- */
  function device() {
    var ua = navigator.userAgent || '', p = navigator.platform || '';
    if (/android/i.test(ua)) return 'android';
    if (/iphone|ipad|ipod/i.test(ua) || (/Mac/.test(p) && navigator.maxTouchPoints > 1)) return 'ios';
    if (/windows/i.test(ua)) return 'windows';
    if (/macintosh|mac os x/i.test(ua)) return 'mac';
    return 'other';
  }
  var ICON = {
    android: '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M17.6 9.48l1.84-3.18a.38.38 0 0 0-.66-.38l-1.86 3.22A11.4 11.4 0 0 0 12 8.15c-1.76 0-3.4.36-4.92 1L5.22 5.92a.38.38 0 1 0-.66.38L6.4 9.48A10.8 10.8 0 0 0 1 18h22a10.8 10.8 0 0 0-5.4-8.52M7 15.25a1.25 1.25 0 1 1 0-2.5 1.25 1.25 0 0 1 0 2.5m10 0a1.25 1.25 0 1 1 0-2.5 1.25 1.25 0 0 1 0 2.5"/></svg>',
    windows: '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M3 5.5 10.5 4.5v7H3zM11.5 4.4 21 3v8.5h-9.5zM3 12.5h7.5v7L3 18.5zM11.5 12.5H21V21l-9.5-1.4z"/></svg>',
    mac: '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M16.4 12.6c0-2.4 2-3.6 2.1-3.6-1.1-1.7-2.9-1.9-3.5-1.9-1.5-.2-2.9.9-3.7.9-.8 0-1.9-.9-3.2-.8-1.6 0-3.1 1-4 2.4-1.7 3-.4 7.4 1.2 9.8.8 1.2 1.8 2.5 3 2.4 1.2 0 1.7-.8 3.1-.8s1.9.8 3.2.8c1.3 0 2.1-1.2 2.9-2.4.9-1.4 1.3-2.7 1.3-2.8-.1 0-2.4-.9-2.4-4M14 5.4c.7-.8 1.1-1.9 1-3-1 0-2.1.6-2.8 1.4-.6.7-1.2 1.8-1 2.9 1 .1 2.1-.5 2.8-1.3"/></svg>',
    down: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M12 3v12m0 0-5-5m5 5 5-5M4 20h16"/></svg>'
  };
  var NAME = { android: 'Android', windows: 'Windows', mac: 'Mac' };
  function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function bi(ne, en) { return '<span class="ne">' + esc(ne) + '</span><span class="en">' + esc(en) + '</span>'; }

  function mainButtons(data) {
    var dev = device();
    var bs = document.querySelectorAll('.cta[data-app]');
    for (var i = 0; i < bs.length; i++) {
      var a = bs[i], app = a.getAttribute('data-app'), d = data[app] || {};
      var hint = document.getElementById('hint-' + app);
      var label, meta, href, it = d[dev];
      if (it && it.url && it.hosted !== 'coming') {
        href = it.url;
        label = bi(NAME[dev] + ' को लागि डाउनलोड', 'Download for ' + NAME[dev]);
        meta = esc('v' + it.version + ' · ' + (it.size / 1e6).toFixed(1) + ' MB · ' + it.needs);
        a.innerHTML = ICON[dev] + '<span>' + label + '<small>' + meta + '</small></span>';
      } else {
        href = '#' + (app === 'mira' ? 'mira-downloads' : 'downloads');
        if ((dev === 'windows' || dev === 'mac') && d[dev] && d[dev].hosted === 'coming') {
          label = bi('चाँडै उपलब्ध', 'Coming soon');
          meta = bi('नयाँ Installer तयार हुँदैछ', 'Verified installer is being prepared');
        } else if (dev === 'ios') {
          label = bi('iPhone को लागि अहिले छैन', 'Not on iPhone yet');
          meta = bi('Android, Windows वा Mac मा चल्छ', 'Runs on Android, Windows or Mac');
        } else {
          label = bi('डाउनलोड गर्नुहोस्', 'Download');
          meta = bi('Android · Windows · Mac — छान्नुहोस्', 'Android · Windows · Mac — pick yours');
        }
        a.innerHTML = ICON.down + '<span>' + label + '<small>' + meta + '</small></span>';
      }
      a.setAttribute('href', href);
      if (isExternal(href)) { a.removeAttribute('download'); a.setAttribute('target', '_blank'); a.setAttribute('rel', 'noopener'); }
      else if (href.charAt(0) === '#') { a.removeAttribute('download'); a.removeAttribute('target'); a.removeAttribute('rel'); }
      else { a.setAttribute('download', ''); a.removeAttribute('target'); a.removeAttribute('rel'); }
      if (hint) {
        hint.innerHTML = it && it.hosted === 'gofile'
          ? bi('gofile.io पेज खुल्छ → फाइलमा Download थिच्नुहोस्। पहिलो पटक चेतावनी आउन सक्छ — तलको FAQ हेर्नुहोस्।', 'A gofile.io page opens → press Download on the file. You may see a warning the first time — see the FAQ below.')
          : (it && dev === 'android' ? bi('पुरानो NEXORA माथि नै install गर्नुहोस् — सबै डाटा रहन्छ।', 'Install it over your old version — all your data stays.') : '');
        if (app === 'mira' && it && dev === 'android') hint.innerHTML = bi('पुरानो MIRA माथि नै install गर्नुहोस्।', 'Install it over your old MIRA.');
      }
    }
  }

  /* ---------- NEXORA / MIRA switch (#mira opens MIRA) ---------- */
  function show(m) {
    root.classList.toggle('mira-on', m);
    var b = document.getElementById('swbtn');
    if (b) { b.textContent = m ? '🏪 NEXORA Business OS' : '🤖 MIRA AI Assistant'; b.setAttribute('href', m ? '#nexora' : '#mira'); }
  }
  function fromHash() { return /^#mira/.test(location.hash); }

  /* ---------- copy sha ---------- */
  function onClick(e) {
    var t = e.target.closest ? e.target.closest('button') : null;
    if (!t) return;
    if (t.hasAttribute('data-lang')) { setLang(t.getAttribute('data-lang')); return; }
    if (t.classList.contains('copy')) {
      var code = t.parentNode.querySelector('code'); if (!code) return;
      var txt = code.textContent.trim();
      var done = function () { var o = t.innerHTML; t.textContent = '✓'; setTimeout(function () { t.innerHTML = o; }, 1400); };
      if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(txt).then(done, function () {});
      else { var r = document.createRange(); r.selectNodeContents(code); var s = getSelection(); s.removeAllRanges(); s.addRange(r); }
    }
  }

  // MIRA card screenshots: tap/click to enlarge (without JS the link opens the image itself)
  function lightbox() {
    var box = document.createElement('div');
    box.id = 'lb'; box.hidden = true; box.setAttribute('role', 'dialog'); box.setAttribute('aria-modal', 'true');
    box.innerHTML = '<button type="button" aria-label="Close">×</button><img alt=""><p></p>';
    document.body.appendChild(box);
    var img = box.querySelector('img'), cap = box.querySelector('p'), last = null;
    function close() { box.hidden = true; img.removeAttribute('src'); document.body.style.overflow = ''; if (last) last.focus(); }
    box.addEventListener('click', close);
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape' && !box.hidden) close(); });
    document.addEventListener('click', function (e) {
      var a = e.target.closest ? e.target.closest('a.lbx') : null;
      if (!a || e.ctrlKey || e.metaKey || e.shiftKey) return;
      e.preventDefault(); last = a;
      var fc = a.parentNode.querySelector('figcaption .' + lang());
      img.src = a.getAttribute('href'); img.alt = (a.querySelector('img') || {}).alt || '';
      cap.textContent = fc ? fc.textContent : '';
      box.hidden = false; document.body.style.overflow = 'hidden'; box.querySelector('button').focus();
    });
  }
  function init() {
    var saved = null; try { saved = localStorage.getItem('nx_lang'); } catch (e) {}
    setLang(saved || 'ne');
    document.addEventListener('click', onClick);
    lightbox();
    var sw = document.getElementById('swbtn');
    if (sw) sw.addEventListener('click', function (e) {
      e.preventDefault();
      var m = !root.classList.contains('mira-on');
      show(m); history.replaceState(null, '', m ? '#mira' : '#nexora'); window.scrollTo(0, 0);
    });
    window.addEventListener('hashchange', function () {
      if (/^#mira/.test(location.hash)) show(true);
      else if (/^#(nexora|downloads)?$/.test(location.hash)) show(false);
    });
    show(fromHash());
    var baked = window.NX_DATA || null;
    if (baked) { apply(baked); mainButtons(baked); }
    if (window.fetch) {
      fetch('site-data.json', { cache: 'no-cache' }).then(function (r) { return r.ok ? r.json() : null; })
        .then(function (d) { if (d) { apply(d); mainButtons(d); } }).catch(function () {});
    }
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();