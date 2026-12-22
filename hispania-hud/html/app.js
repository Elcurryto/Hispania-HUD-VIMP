// hispania-speedometer's page: the game sends the speed (m/s), which way the car goes, its top speed and its health
// every ~60 ms; this glides between them every frame and works out the revs and the gear like a six-speed
// automatic (GTA VI has no natives for either).
(() => {
  const $ = (id) => document.getElementById(id);
  const plateEl = $('plate'), plateBox = $('plateBox'), dash = $('dash'), speedEl = $('speed'), gearEl = $('gear'), unitsEl = $('units');
  const gearTile = $('gearTile'), rpmNum = $('rpmnum'), leds = $('leds'), ledEls = [...leds.children];
  const MAX_K = 8;
  let units = 'kmh';

  // ---- the gearbox ----
  // Each gear's share of the car's top speed; after an upshift the revs fall back to ~45 %.
  const EDGES = [0, 0.16, 0.31, 0.46, 0.62, 0.79, 1.0];
  const IDLE = 0.11, SHIFT_AT = 0.92;
  let gear = 1;
  function box(v, forward, top) {
    top = top > 5 ? top : 55;
    if (forward < -0.6) return { gear: 'R', rpm: Math.min(IDLE + (v / (top * 0.18)) * 0.6, 0.75) };
    if (v < 0.6) { gear = 1; return { gear: 'N', rpm: IDLE }; }
    const f = Math.min(v / top, 1.05);
    // A little hysteresis, so a car held at a gear's edge does not shift back and forth.
    while (gear < 6 && f > EDGES[gear] + 0.005) gear++;
    while (gear > 1 && f < EDGES[gear - 1] - 0.03) gear--;
    const lo = EDGES[gear - 1], hi = EDGES[gear];
    const t = Math.max(0, Math.min((f - lo) / (hi - lo), 1.06));
    const from = gear === 1 ? IDLE + 0.05 : 0.45;
    return { gear: String(gear), rpm: Math.min(from + (0.95 - from) * t, 1) };
  }

  // ---- state ----
  const want = { speed: 0, forward: 0, top: 55, engine: 1000, body: 1000 };
  let shownSpeed = 0, shownRpm = IDLE, last = performance.now(), lastWant = 0, prevSpeed = 0, accel = 0;
  let lastNum = -1, lastLit = -1, lastRpmTxt = '', lastGear = '';

  function frame(now) {
    const dt = Math.min((now - last) / 1000, 0.1);
    last = now;
    const k = 1 - Math.exp(-dt * 10);
    shownSpeed += (want.speed - shownSpeed) * k;
    const g = box(shownSpeed, want.forward, want.top);
    // On the throttle the needle sits a little higher, off it a little lower.
    const goal = Math.max(IDLE, Math.min(1, g.rpm + Math.max(-0.05, Math.min(0.06, accel * 0.012))));
    shownRpm += (goal - shownRpm) * (1 - Math.exp(-dt * (goal < shownRpm ? 9 : 14)));
    if (g.gear === 'N') shownRpm += Math.sin(now / 90) * 0.002;  // idle wobble

    // Speed, always three digits: the leading zeros are dimmed.
    const n = Math.min(999, Math.round(units === 'mph' ? shownSpeed * 2.23694 : shownSpeed * 3.6));
    if (n !== lastNum) {
      lastNum = n;
      const digits = n > 0 ? String(n) : '';
      speedEl.innerHTML = `<span class="z">${'0'.repeat(3 - digits.length)}</span>${digits}`;
    }
    if (g.gear !== lastGear) { lastGear = g.gear; gearEl.textContent = g.gear; }
    gearTile.classList.toggle('shift', shownRpm >= SHIFT_AT && g.gear !== 'R');
    gearTile.classList.toggle('rev', g.gear === 'R');

    const r = Math.max(0, Math.min(shownRpm, 1));
    const rt = (r * MAX_K).toFixed(1);
    if (rt !== lastRpmTxt) { lastRpmTxt = rt; rpmNum.textContent = rt; }
    // Fourteen bars: green, then gualda, then red; all flash at the shift point.
    const lit = Math.round(r * ledEls.length);
    if (lit !== lastLit) {
      lastLit = lit;
      ledEls.forEach((el, i) => { el.className = i < lit ? (i < 8 ? 'g' : i < 11 ? 'y' : 'r') : ''; });
    }
    leds.classList.toggle('flash', r >= SHIFT_AT);
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);

  // GTA V gives a vehicle's health as 0..1000; GTA VI may not (in the first test both bars stayed empty): the
  // scale is taken from the largest value seen in this car, 1, 100 or 1000. A missing value hides the line.
  const scale = { eng: 0, body: 0 };
  const guess = (hp) => (hp > 100 ? 1000 : hp > 1.5 ? 100 : 1);
  const bar = (group, line, tile, hp, key, color) => {
    if (typeof hp !== 'number' || !isFinite(hp)) { group.style.visibility = 'hidden'; tile.classList.remove('warn'); return; }
    group.style.visibility = '';
    scale[key] = Math.max(scale[key], guess(hp));
    const f = Math.max(0, Math.min(hp / scale[key], 1));
    line.style.strokeDashoffset = (100 * (1 - f)).toFixed(1);
    line.style.strokeOpacity = f < 0.01 ? 0 : 1;
    line.style.stroke = color(f);
    line.style.color = color(f);
    tile.classList.toggle('warn', f <= 0.3);
  };
  const engColor = (f) => (f > 0.6 ? 'var(--accent)' : f > 0.3 ? '#ff8a1f' : '#e1142b');
  const bodyColor = (f) => (f > 0.6 ? '#ff4a14' : f > 0.3 ? '#ff8a1f' : '#e1142b');

  window.addEventListener('message', (e) => {
    const m = e.data || {};
    if (m.type === 'setup') {
      units = m.units === 'mph' ? 'mph' : 'kmh';
      unitsEl.textContent = units === 'mph' ? 'mph' : 'km/h';
      lastNum = -1;
      dash.className = `dash ${['bottom-left', 'bottom-center'].includes(m.position) ? m.position : 'bottom-right'}`;
      const s = document.documentElement.style;
      // The page is as large as the game's window: offsets and size follow its height, as on a 1080p screen.
      const u = window.innerHeight / 1080;
      s.setProperty('--ox', `${(m.offsetX ?? 40) * u}px`);
      s.setProperty('--oy', `${(m.offsetY ?? 40) * u}px`);
      s.setProperty('--scale', String((m.scale || 1) * u));
      if (m.accent) s.setProperty('--accent', m.accent);
      const p = String(m.plate == null ? 'HISPANIA' : m.plate).trim().toUpperCase();
      plateEl.textContent = p;
      plateBox.hidden = p === '';
    } else if (m.type === 'car') {
      const now = performance.now();
      const dt = lastWant ? Math.max((now - lastWant) / 1000, 0.016) : 0.06;
      accel = accel * 0.6 + ((m.speed - prevSpeed) / dt) * 0.4;
      prevSpeed = m.speed;
      lastWant = now;
      Object.assign(want, m);
      bar($('gEng'), $('lEng'), $('engTile'), m.engine, 'eng', engColor);
      bar($('gBody'), $('lBody'), $('bodyTile'), m.body, 'body', bodyColor);
      dash.hidden = false;
    } else if (m.type === 'hide') {
      dash.hidden = true;
      scale.eng = scale.body = 0;  // the next car may differ
    }
  });

  // The game may have sent its setup before this page loaded.
  fetch(`https://${typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hispania-speedometer'}/ready`, {
    method: 'POST', body: '{}',
  }).catch(() => {});
})();
