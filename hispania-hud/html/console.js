// Sugerencias de comandos (Tab completa) e historial (flechas)
(function () {
  var input = document.getElementById('chatInput'), box = document.getElementById('chatSuggest');
  var all = [], shown = [], sel = 0, history = [], pos = 0;
  function draw() {
    var v = input.value;
    shown = v.charAt(0) === '/' && v.indexOf(' ') < 0
      ? all.filter(function (c) { return c.name.toLowerCase().indexOf(v.slice(1).toLowerCase()) === 0; }) : [];
    sel = Math.max(0, Math.min(sel, shown.length - 1));
    box.hidden = !shown.length;
    box.textContent = '';
    shown.forEach(function (c, i) {
      var row = document.createElement('div'), b = document.createElement('b'), s = document.createElement('span');
      b.textContent = '/' + c.name; s.textContent = c.desc;
      row.className = i === sel ? 'on' : '';
      row.append(b, s);
      row.onmousedown = function (e) { e.preventDefault(); pick(i); };
      box.appendChild(row);
    });
    if (box.children[sel]) box.children[sel].scrollIntoView({ block: 'nearest' });
  }
  function pick(i) { input.value = '/' + shown[i].name + ' '; input.focus(); draw(); }
  function remember() {
    var v = input.value.trim();
    if (v) { history.push(v); pos = history.length; }
  }
  input.addEventListener('input', function () { sel = 0; draw(); });
  // en captura: se ejecuta antes de que script.js envie y vacie el campo
  window.addEventListener('keydown', function (e) {
    if (e.target !== input) return;
    var step = e.key === 'ArrowDown' ? 1 : e.key === 'ArrowUp' ? -1 : 0;
    if (e.key === 'Tab') { e.preventDefault(); if (shown.length) pick(sel); }
    else if (e.key === 'Enter') { remember(); setTimeout(draw, 0); }
    else if (step) {
      e.preventDefault();
      if (shown.length) { sel = (sel + step + shown.length) % shown.length; draw(); }
      else if (history.length) {
        pos = Math.max(0, Math.min(history.length, pos + step));
        input.value = history[pos] || '';
      }
    }
  }, true);
  document.getElementById('chatSendButton').addEventListener('click', function () { remember(); setTimeout(draw, 0); }, true);
  document.querySelectorAll('#chatPanel [data-command]').forEach(function (b) {
    b.addEventListener('click', function () { setTimeout(draw, 0); });
  });
  window.addEventListener('message', function (e) {
    var m = e.data || {};
    if (m.action === 'chat:commands') { all = Array.isArray(m.data) ? m.data : []; draw(); }
  });
})();
