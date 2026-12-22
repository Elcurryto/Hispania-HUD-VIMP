(function () {
  'use strict';

  var CIRC = 2 * Math.PI * 18; // circunferencia del anillo (r = 18)
  var hud = document.getElementById('hud');
  var hudSettings = document.getElementById('hudSettings');
  var chatPanel = document.getElementById('chatPanel'), chatInput = document.getElementById('chatInput'), chatLines = document.getElementById('chatLines');
  var gauges = {};
  Array.prototype.forEach.call(document.querySelectorAll('.gauge'), function (g) {
    gauges[g.getAttribute('data-key')] = {
      el: g,
      fill: g.querySelector('.fill'),
      val: g.querySelector('.val')
    };
  });

  var el = {
    name: document.getElementById('name'),
    pid: document.getElementById('pid'),
    cid: document.getElementById('cid'),
    charchip: document.getElementById('charchip'),
    cash: document.getElementById('cash'),
    bank: document.getElementById('bank')
  };

  var fmt;
  try { fmt = new Intl.NumberFormat('es-ES', { useGrouping: 'always' }); }
  catch (e) { fmt = new Intl.NumberFormat('es-ES'); }

  var last = { cash: null, bank: null };
  var flashTimers = {};

  function clamp(v) { v = Number(v); if (!isFinite(v)) v = 0; return Math.max(0, Math.min(100, v)); }

  function setGauge(key, value, low) {
    var g = gauges[key];
    if (!g) return;
    var pct = clamp(value);
    g.fill.style.strokeDasharray = CIRC;
    g.fill.style.strokeDashoffset = CIRC * (1 - pct / 100);
    g.val.textContent = Math.round(pct);
    g.el.classList.toggle('low', pct <= low);
  }

  function setMoney(key, value, currency) {
    var node = el[key];
    var n = Math.floor(Number(value) || 0);
    var sign = n < 0 ? '-' : '';
    node.textContent = sign + currency + fmt.format(Math.abs(n));
    var prev = last[key];
    if (prev !== null && prev !== n) {
      node.classList.remove('up', 'down');
      void node.offsetWidth;
      node.classList.add(n > prev ? 'up' : 'down');
      clearTimeout(flashTimers[key]);
      flashTimers[key] = setTimeout(function () { node.classList.remove('up', 'down'); }, 700);
    }
    last[key] = n;
  }

  function update(d) {
    var low = typeof d.low === 'number' ? d.low : 20;
    setGauge('health', d.health, low);
    setGauge('concentration', d.concentration, low);
    setGauge('thirst', d.thirst, low);
    setGauge('food', d.food, low);

    var cur = d.currency || '$';
    setMoney('cash', d.cash, cur);
    setMoney('bank', d.bank, cur);

    el.name.textContent = d.name || 'Personaje sin cargar';
    var vh=document.getElementById('vHealth'); if(vh) vh.textContent=Math.round(d.health||0)+'%';
    var vt=document.getElementById('vThirst'); if(vt) vt.textContent=Math.round(d.thirst||0)+'%';
    var vf=document.getElementById('vFood'); if(vf) vf.textContent=Math.round(d.food||0)+'%';
    var vs=document.getElementById('vStamina'); if(vs) vs.textContent=Math.round(d.stamina||100)+'%';
    var va=document.getElementById('vArmor'); if(va) va.textContent=Math.round(d.armor||0)+'%';
    var vs=document.getElementById('vStamina'); if(vs) vs.textContent=Math.round(d.stamina||100)+'%';
    var va=document.getElementById('vArmor'); if(va) va.textContent=Math.round(d.armor||0)+'%';
    el.pid.textContent = d.id || 0;
    if (d.charId !== null && d.charId !== undefined && d.charId !== '') {
      el.cid.textContent = d.charId;
      el.charchip.hidden = false;
    } else {
      el.charchip.hidden = true;
    }
  }

  window.addEventListener('message', function (e) {
    var m = e.data;
    if (!m || typeof m !== 'object') return;
    if (m.action === 'update' && m.data) update(m.data);
    else if (m.action === 'visible') { hud.classList.toggle('hidden', !m.value); document.body.classList.toggle('hud-off', !m.value); }
    else if(m.action==='settings:open') openSettings();
    else if(m.action==='vehicleState') document.body.classList.toggle('in-vehicle', !!m.value);
    else if(m.action==='voiceState') { var mic=document.querySelector('.mic'); if(mic){ mic.classList.toggle('talking', !!m.talking); mic.classList.toggle('voice-offline', !m.connected); mic.setAttribute('title', !m.connected ? 'Voz desconectada' : (m.talking ? 'Transmitiendo voz' : 'Micrófono en espera')); } }
  });


  function post(endpoint, data) {
    var res = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'hispania-hud';
    return fetch('https://' + res + '/' + endpoint, {method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify(data||{})}).catch(function(){});
  }
  function addChat(m) {
    if (!chatLines) return;
    var row=document.createElement('div'); row.className='chatline '+String(m.type||'OOC').toLowerCase();
    var tag=document.createElement('b'); tag.className='tag'; tag.textContent=m.type||'OOC';
    var who=document.createElement('strong'); who.textContent=(m.name||'Jugador')+' ['+(m.id||0)+']';
    var msg=document.createElement('span'); msg.textContent=' '+(m.message||'');
    if(m.id===0) who.textContent=m.name||'Servidor';
    row.appendChild(tag); row.appendChild(who); row.appendChild(msg); chatLines.appendChild(row);
    while(chatLines.children.length>80) chatLines.removeChild(chatLines.firstChild);
    chatLines.scrollTop = chatLines.scrollHeight;
  }
  function openChat(){ if(!chatPanel)return; chatPanel.classList.add('open'); if(chatInput){ chatInput.focus(); } }
  function closeChat(){ if(!chatPanel)return; chatPanel.classList.remove('open'); if(chatInput) chatInput.blur(); }
  function sendChatMessage(){
    if(!chatInput) return;
    var value=chatInput.value.trim();
    if(!value) return;
    post('chatSend',{message:value});
    chatInput.value='';
    // Mantiene el NUI abierto y enfocado: evita el parpadeo al enviar mensajes seguidos.
    chatInput.focus();
  }
  if(chatInput){
    chatInput.addEventListener('keydown',function(ev){
      if(ev.key==='Enter'){ ev.preventDefault(); sendChatMessage(); }
    });
  }
  // Cierre global del panel: ESC o SUPR/DEL, aunque el foco no este en el input.
  // Se captura antes que otros listeners para evitar que DEL borre texto o ESC abra pausa.
  window.addEventListener('keydown',function(ev){
    var isCloseKey = ev.key === 'Escape' || ev.key === 'Delete' || ev.key === 'Del' || ev.code === 'Delete';
    if(!isCloseKey || !chatPanel || !chatPanel.classList.contains('open')) return;
    ev.preventDefault();
    ev.stopPropagation();
    if(typeof ev.stopImmediatePropagation === 'function') ev.stopImmediatePropagation();
    post('chatClose',{});
    closeChat();
  }, true);
  var chatSendButton=document.getElementById('chatSendButton');
  if(chatSendButton) chatSendButton.addEventListener('click',sendChatMessage);
  // Los accesos rápidos escriben el comando; el jugador completa el texto y decide cuándo enviarlo.
  document.querySelectorAll('#chatPanel [data-command]').forEach(function(button){
    button.addEventListener('click',function(){
      if(!chatInput) return;
      var command=button.getAttribute('data-command') || '';
      var current=chatInput.value.replace(/^\\s+/, '');
      chatInput.value=command + (current && !current.startsWith(command.trim()) ? current : '');
      chatInput.focus();
      chatInput.setSelectionRange(chatInput.value.length, chatInput.value.length);
    });
  });
  window.addEventListener('message',function(e){
    var m=e.data||{};
    if(m.action==='chat:toggle'){ if(m.value) openChat(); else closeChat(); }
    else if(m.action==='chat:message') addChat(m.data||{});
    else if(m.action==='notify') { var n=document.createElement('div'); n.className='notification'; n.textContent=String(m.message||''); document.getElementById('notifyStack').appendChild(n); setTimeout(function(){n.remove();},5000); }
  });
  // Configuracion /hud: visibilidad y colores por jugador, guardados localmente.
  var defaultVisibility = {brand:true,topInfo:true,card:true,rightVitals:true,locationPanel:true,chatPanel:true,notifyStack:true,dash:true};
  function loadSettings(){
    var saved={}; try{saved=JSON.parse(localStorage.getItem('hispaniaHudSettings')||'{}')}catch(e){}
    document.querySelectorAll('[data-visible]').forEach(function(input){
      var key=input.getAttribute('data-visible'); input.checked=saved.visibility&&saved.visibility[key]!==undefined?saved.visibility[key]:true; applyVisibility(key,input.checked);
      input.addEventListener('change',function(){applyVisibility(key,input.checked);saveSettings();});
    });
    document.querySelectorAll('[data-color]').forEach(function(input){
      var key=input.getAttribute('data-color'); if(saved.colors&&saved.colors[key]) input.value=saved.colors[key];
      document.documentElement.style.setProperty(key,input.value);
      input.addEventListener('input',function(){document.documentElement.style.setProperty(key,input.value);saveSettings();});
    });
  }
  function applyVisibility(key,on){var node=document.getElementById(key);if(node)node.style.display=on?'':'none';}
  function saveSettings(){var data={visibility:{},colors:{}};document.querySelectorAll('[data-visible]').forEach(function(i){data.visibility[i.dataset.visible]=i.checked});document.querySelectorAll('[data-color]').forEach(function(i){data.colors[i.dataset.color]=i.value});try{localStorage.setItem('hispaniaHudSettings',JSON.stringify(data))}catch(e){}}
  function closeSettings(){if(hudSettings)hudSettings.hidden=true;document.body.classList.remove('settings-open');post('settingsClose',{});}
  function openSettings(){if(hudSettings){hudSettings.hidden=false;document.body.classList.add('settings-open');}}
  document.getElementById('settingsClose')?.addEventListener('click',closeSettings);
  document.getElementById('settingsReset')?.addEventListener('click',function(){try{localStorage.removeItem('hispaniaHudSettings')}catch(e){};document.querySelectorAll('[data-visible]').forEach(function(i){i.checked=true;applyVisibility(i.dataset.visible,true)});document.querySelectorAll('[data-color]').forEach(function(i){i.value=i.defaultValue;document.documentElement.style.setProperty(i.dataset.color,i.value)});saveSettings();});
  window.addEventListener('keydown',function(e){if(e.key==='Escape'&&hudSettings&&!hudSettings.hidden){e.preventDefault();closeSettings();}});
  loadSettings();



  function tickClock(){ var d=new Date(); var c=document.getElementById('clock'), dt=document.getElementById('date'); if(c){ c.firstChild.nodeValue=d.toLocaleTimeString('es-ES',{hour:'2-digit',minute:'2-digit'}); } if(dt)dt.textContent=d.toLocaleDateString('es-ES'); }
  tickClock(); setInterval(tickClock,10000);

  // Recupera el estado visual si Windows/overlay del sistema provoca una perdida de foco.
  // El cliente vuelve a enviar el estado visible en el heartbeat.
  document.addEventListener('visibilitychange', function () {
    if (!document.hidden) ready();
  });
  window.addEventListener('focus', function () { ready(); });

  // Avisa al cliente de que la pagina ya cargo (el cliente tambien reenvia cada pocos segundos).
  function ready() {
    var res = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'hispania-hud';
    try {
      fetch('https://' + res + '/ready', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: '{}'
      }).catch(function () {});
    } catch (err) { /* sin conexion con el cliente: el reenvio periodico lo cubre */ }
  }
  setTimeout(ready, 300);
})();
