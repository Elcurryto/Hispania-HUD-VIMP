(function () {
  'use strict';
  var root = document.createElement('div');
  root.id = 'vs'; root.hidden = true;
  root.innerHTML = '<div class="vs-win"><div class="vs-head"><div class="vs-title">HISPANIA <b>VIP</b><small>Concesionario exclusivo</small></div><div class="vs-bal"><small id="vs-cur">VIP COINS</small><b id="vs-bal">0</b></div><button class="vs-x" data-a="close">✕</button></div><div class="vs-tabs"><button data-f="all" class="on">Catálogo</button><button data-f="owned">Mi garaje</button></div><div class="vs-grid" id="vs-grid"></div><div class="vs-toast" id="vs-toast" hidden></div><div class="vs-modal" id="vs-modal" hidden><div><h3>Confirmar compra</h3><p id="vs-ask"></p><button data-a="no">Cancelar</button><button data-a="yes" class="vs-gold">Comprar</button></div></div></div>';
  document.body.appendChild(root);
  var $ = function (id) { return document.getElementById('vs-' + id); };
  var S = { items: [], balance: 0 }, filter = 'all', pending = null, busy = false, timer, busyTimer;
  function post(name, body) {
    var res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hispania-hud';
    fetch('https://' + res + '/' + name, { method: 'POST', body: JSON.stringify(body || {}) }).catch(function () {});
  }
  function fmt(n) { return String(Math.floor(n || 0)).replace(/\B(?=(\d{3})+(?!\d))/g, '.'); }
  function esc(s) { return String(s || '').replace(/[&<>"]/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); }
  function render() {
    $('bal').textContent = fmt(S.balance);
    $('cur').textContent = String(S.currency || 'VIP Coins').toUpperCase();
    var list = (Array.isArray(S.items) ? S.items : []).filter(function (i) { return filter === 'all' || i.owned; });
    $('grid').innerHTML = list.map(function (i) {
      var btn = i.owned
        ? (i.kind === 'vehicle' ? '<button class="vs-green" data-a="spawn" data-id="' + esc(i.id) + '">Sacar vehículo</button>' : '<button disabled>En propiedad</button>')
        : S.balance < i.price ? '<button disabled>Te faltan ' + fmt(i.price - S.balance) + '</button>'
        : '<button class="vs-gold" data-a="buy" data-id="' + esc(i.id) + '"' + (busy ? ' disabled' : '') + '>Comprar</button>';
      var tier = i.price >= 5000 ? ['alta', 'Exclusivo'] : i.price >= 2500 ? ['media', 'Premium'] : ['base', 'VIP'];
      return '<div class="vs-card ' + tier[0] + '"><div class="vs-art"><span>' + (/moto/i.test(i.id) ? '🏍️' : i.kind === 'vehicle' ? '🏎️' : '🎁') + '</span><img src="img/' + esc(i.id) + '.png" alt="" onerror="this.remove()" onload="this.previousSibling.remove()"><em>' + (i.owned ? 'TUYO' : tier[1]) + '</em></div><h4>' + esc(i.label) + '</h4><p>' + esc(i.description) + '</p><strong>' + fmt(i.price) + ' <small>coins</small></strong>' + btn + '</div>';
    }).join('') || '<div class="vs-empty">Aún no tienes nada aquí.</div>';
  }
  function close() { root.hidden = true; $('modal').hidden = true; post('vipClose'); }
  root.addEventListener('click', function (e) {
    var b = e.target.closest('button'); if (!b) return;
    var a = b.dataset.a, id = b.dataset.id;
    if (b.dataset.f) {
      filter = b.dataset.f;
      root.querySelectorAll('[data-f]').forEach(function (x) { x.classList.toggle('on', x === b); });
      render();
    } else if (a === 'close') close();
    else if (a === 'spawn') { root.hidden = true; post('vipSpawn', { id: id }); }
    else if (a === 'buy') {
      pending = S.items.filter(function (x) { return x.id === id; })[0];
      $('ask').textContent = pending.label + ' por ' + fmt(pending.price) + ' coins';
      $('modal').hidden = false;
    } else if (a === 'no') $('modal').hidden = true;
    else if (a === 'yes' && pending && !busy) {
      $('modal').hidden = true; busy = true; post('vipBuy', { id: pending.id }); render();
      busyTimer = setTimeout(function () { busy = false; render(); }, 4000);
    }
  });
  window.addEventListener('keydown', function (e) {
    if (root.hidden || e.key !== 'Escape') return;
    e.preventDefault(); e.stopImmediatePropagation();
    if ($('modal').hidden) close(); else $('modal').hidden = true;
  }, true);
  window.addEventListener('message', function (e) {
    var m = e.data || {};
    if (m.action !== 'vip:shop' || !m.data) return;
    S = m.data; busy = false; clearTimeout(busyTimer); root.hidden = false; render();
    if (S.notice) {
      var t = $('toast'); t.textContent = S.notice.text; t.className = 'vs-toast' + (S.notice.ok ? '' : ' bad'); t.hidden = false;
      clearTimeout(timer); timer = setTimeout(function () { t.hidden = true; }, 3000);
    }
  });
})();
