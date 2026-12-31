/* The hands-on tour. Load pets.css, pets.js, tour.css, then this file.
   window.tour.show(page) draws a page, window.tour.done(message) marks it done.
   All text goes in with textContent. */
(function () {
  'use strict';
  var NAMES = { '⌃': 'control', '⇧': 'shift', '⌥': 'option', '⌘': 'command', 'Space': '' };
  var root, page = {}, isDone = false, box = null, petName = 'Cat';

  function post(x) {
    var h = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.tour;
    if (h) h.postMessage(x);
    else if (window.tourLog) window.tourLog(x);
  }
  function el(tag, cls, text) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }
  function still() { return window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches; }

  function drawPet(pose) {
    var slot = root.querySelector('.t-pet');
    if (!slot || !window.petSvg) return;
    var kind = (typeof PETS !== 'undefined' && PETS[petName]) ? petName : 'Cat';
    var size = slot.classList.contains('small') ? 84 : 124;
    slot.innerHTML = petSvg(kind, pose || '', size); /* our own artwork, no page data */
  }
  function poke() {
    drawPet('poke');
    clearTimeout(poke.t);
    poke.t = setTimeout(function () { drawPet(isDone ? '' : page.pose); }, 1300);
  }

  function button(cls, parts, msg) {
    var b = el('button', cls);
    b.type = 'button';
    parts.forEach(function (p) { b.appendChild(el(p[0], p[1], p[2])); });
    b.addEventListener('mousedown', function (e) { e.preventDefault(); }); /* keep focus in the box */
    b.addEventListener('click', function () { post(msg); });
    return b;
  }

  function keyRow() {
    var wrap = el('div', 't-keys' + (page.hold ? ' hold' : ''));
    var row = el('div', 't-caps');
    row.setAttribute('aria-label', (page.hold ? 'Hold ' : 'Press ') + page.keys.join(' '));
    page.keys.forEach(function (k, i) {
      var cap = el('span', 't-cap' + (k === 'Space' ? ' wide' : '') + (i === page.keys.length - 1 ? ' main' : ' mod'));
      cap.appendChild(el('b', '', k));
      if (NAMES[k]) cap.appendChild(el('small', '', NAMES[k]));
      row.appendChild(cap);
    });
    wrap.appendChild(row);
    var under = el('div', 't-under');
    if (page.hold) {
      var wave = el('span', 't-wave');
      for (var i = 0; i < 5; i++) wave.appendChild(el('i'));
      under.appendChild(wave);
    }
    under.appendChild(el('span', 't-hint', page.hold ? 'Hold, talk, let go' : 'Press together'));
    wrap.appendChild(under);
    return wrap;
  }

  function footer() {
    var f = el('footer', 't-foot');
    var back = button('t-btn back', [['kbd', '', '←'], ['span', '', 'Back']], 'back');
    if (!(page.step > 0)) back.style.visibility = 'hidden';
    var task = hasTask() && !isDone;
    var next = button('t-btn next' + (task ? '' : ' primary'),
      [['kbd', '', '↵'], ['span', '', page.last ? 'Finish' : task ? 'Skip' : 'Next']], 'next');
    var close = button('t-btn close', [['kbd', '', 'Esc'], ['span', '', 'Close']], 'close');
    f.appendChild(back); f.appendChild(next); f.appendChild(close);
    return f;
  }
  function hasTask() { return !!(page.keys && page.keys.length) && !page.last && !page.cards; }

  function dots() {
    var d = el('div', 't-dots');
    var n = page.total || 0;
    if (n > 1) {
      d.setAttribute('aria-label', 'Page ' + Math.min(page.step + 1, n) + ' of ' + n);
      for (var i = 0; i < n; i++)
        d.appendChild(el('i', i === page.step ? 'on' : (i < page.step ? 'past' : '')));
    }
    return d;
  }

  function show(o) {
    if (!document.body) { document.addEventListener('DOMContentLoaded', function () { show(o); }); return; }
    page = o || {};
    page.step = page.step || 0;
    page.keys = page.keys || [];
    page.cards = page.cards && page.cards.length ? page.cards.slice(0, 4) : null;
    if (page.pet) petName = page.pet;
    isDone = false;
    box = null;
    if (!root) {
      root = document.getElementById('tour');
      if (!root) { root = el('div'); root.id = 'tour'; document.body.appendChild(root); }
    }
    root.textContent = '';
    var full = !!(page.say && page.field); /* bubble, box and keys on one page: tighter */
    root.className = page.cards ? 'has-cards' : page.last ? 'is-end' : full ? 'full' : '';

    root.appendChild(dots());
    var main = el('main', 't-page');
    var pet = el('div', 't-pet' + (page.cards || full ? ' small' : ''));
    pet.addEventListener('click', poke);
    main.appendChild(pet);
    main.appendChild(el('h1', '', page.title || ''));
    var p = el('p', 't-text', page.text || '');
    p.setAttribute('aria-live', 'polite');
    main.appendChild(p);

    var act = el('div', 't-act');
    if (page.cards) {
      var grid = el('div', 't-cards');
      page.cards.forEach(function (c) {
        var card = el('div', 't-card');
        card.appendChild(el('h2', '', c.title || ''));
        card.appendChild(el('p', '', c.text || ''));
        grid.appendChild(card);
      });
      act.appendChild(grid);
    }
    if (page.say) {
      var say = el('div', 't-say');
      say.appendChild(el('small', '', 'Say'));
      say.appendChild(el('span', '', '“' + page.say + '”'));
      act.appendChild(say);
    }
    if (page.field) { /* a field of only spaces gives an empty box */
      box = el('textarea', 't-field');
      box.rows = 2;
      box.spellcheck = false;
      box.value = String(page.field).trim() ? page.field : '';
      box.placeholder = 'Your words land here';
      box.setAttribute('aria-label', 'Practice text box');
      box.addEventListener('input', function () { root.classList.toggle('typing', edited()); post('text:' + box.value); });
      box.addEventListener('focus', function () { root.classList.toggle('typing', edited()); });
      box.addEventListener('blur', function () { root.classList.remove('typing'); });
      act.appendChild(box);
    }
    if (page.pick && typeof PETS !== 'undefined') act.appendChild(picker());
    if (page.keys.length && !page.cards) act.appendChild(keyRow());
    main.appendChild(act);
    root.appendChild(main);
    root.appendChild(footer());
    drawPet(page.pose);
    if (box) {
      var b = box, grab = function () { if (b === box && !isDone) { b.focus(); b.select(); } };
      grab(); setTimeout(grab, 60);
    }
    if (page.done) done(page.doneText);
  }

  function edited() { return !!box && box.value !== (String(page.field).trim() ? page.field : ''); }

  function picker() {
    var row = el('div', 't-pick');
    Object.keys(PETS).forEach(function (k) {
      var b = el('button', k === petName ? 'on' : '');
      b.type = 'button';
      b.title = PETS[k].n;
      b.setAttribute('aria-label', PETS[k].n);
      b.innerHTML = petSvg(k, '', 40);
      b.addEventListener('mousedown', function (e) { e.preventDefault(); });
      b.addEventListener('click', function () {
        petName = k;
        row.querySelectorAll('button').forEach(function (x) { x.className = x === b ? 'on' : ''; });
        post('pet:' + k);
        if (!isDone) done('Say hello to ' + PETS[k].n + '.'); else drawPet('yay');
      });
      row.appendChild(b);
    });
    return row;
  }

  function burst() {
    if (still()) return;
    var host = root.querySelector('.t-pet');
    var b = el('div', 't-burst');
    var colours = ['#4cd97b', '#ffcb3d', '#ff6288', '#55b7f5', '#8f7cf5'];
    for (var i = 0; i < 16; i++) {
      var bit = el('i');
      var a = i / 16 * Math.PI * 2, r = i % 2 ? 108 : 78;
      bit.style.setProperty('--x', Math.round(Math.cos(a) * r * 1.25) + 'px');
      bit.style.setProperty('--y', Math.round(Math.sin(a) * r * 0.72) + 'px');
      bit.style.background = colours[i % colours.length];
      b.appendChild(bit);
    }
    host.appendChild(b);
    setTimeout(function () { b.remove(); }, 900);
  }

  function done(message) {
    if (!root || isDone) return;
    isDone = true;
    root.classList.add('done');
    if (box) box.blur(); /* so Enter goes to the next page */
    var p = root.querySelector('.t-text');
    p.textContent = message || 'Done.';
    p.classList.remove('pop'); void p.offsetWidth; p.classList.add('pop');
    var hint = root.querySelector('.t-hint');
    if (hint) hint.textContent = '✓ You did it';
    root.replaceChild(footer(), root.querySelector('.t-foot'));
    drawPet('yay');
    burst();
  }

  document.addEventListener('keydown', function (e) {
    if (!root || e.ctrlKey || e.metaKey || e.altKey || e.isComposing || e.repeat) return;
    if (e.key === 'Escape') { e.preventDefault(); post('close'); return; }
    if (box && document.activeElement === box && edited()) return; /* an untouched box leaves the arrows to the tour */
    if (e.key === 'Enter' || e.key === 'ArrowRight') { e.preventDefault(); post('next'); }
    else if (e.key === 'ArrowLeft' && page.step > 0) { e.preventDefault(); post('back'); }
  });

  window.tour = { show: show, done: done };
})();
