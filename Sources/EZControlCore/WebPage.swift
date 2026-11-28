// The phone controller page. Self-contained (no external requests) so it works offline on the LAN.
public enum WebPage {
    public static let html = #"""
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="theme-color" content="#0b0d12">
<title>EZControl</title>
<style>
  :root {
    --bg: #0b0d12; --panel: #151821; --panel2: #1c2030; --line: #262b3b;
    --text: #eef0f6; --dim: #8a90a6; --accent: #4f6bff; --accent2: #2d9bff; --bad: #ff5d6c; --good: #34d399;
  }
  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
  html, body { margin: 0; height: 100%; background: var(--bg); color: var(--text);
    font: 16px/1.35 -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", Roboto, sans-serif;
    overscroll-behavior: none; -webkit-user-select: none; user-select: none; -webkit-touch-callout: none; }
  body { position: fixed; inset: 0; display: flex; flex-direction: column;
    padding: env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left); }
  header { display: flex; align-items: center; gap: 10px; padding: 12px 16px; }
  .mark { width: 28px; height: 28px; border-radius: 8px; flex: none;
    background: linear-gradient(145deg, #6a5cff, #2d9bff); display: grid; place-items: center; }
  .brand { font-weight: 650; letter-spacing: -.01em; }
  .dot { width: 8px; height: 8px; border-radius: 50%; background: var(--dim); margin-left: auto; transition: background .2s; }
  .dot.on { background: var(--good); box-shadow: 0 0 10px var(--good); }
  .tabs { display: none; margin: 0 16px 12px; padding: 4px; background: var(--panel); border-radius: 12px; }
  .tabs.show { display: flex; }
  .tabs button { flex: 1; border: 0; background: none; color: var(--dim); font: inherit; font-weight: 600;
    padding: 9px; border-radius: 9px; transition: all .15s; }
  .tabs button.active { background: var(--panel2); color: var(--text); box-shadow: 0 1px 3px #0006; }
  main { flex: 1; display: flex; min-height: 0; padding: 0 16px 16px; }
  section { display: none; flex: 1; flex-direction: column; gap: 12px; min-height: 0; }
  section.show { display: flex; }

  /* Pairing */
  #pair { justify-content: center; align-items: center; text-align: center; gap: 18px; padding-bottom: 12vh; }
  #pair h1 { font-size: 22px; margin: 0; letter-spacing: -.02em; }
  #pair p { margin: 0; color: var(--dim); max-width: 280px; }
  #code { width: 260px; font: 600 40px/1 ui-monospace, "SF Mono", Menlo, monospace; letter-spacing: .3em;
    text-align: center; padding: 16px 0 16px .3em; color: var(--text); background: var(--panel);
    border: 2px solid var(--line); border-radius: 16px; outline: none; -webkit-user-select: text; user-select: text; }
  #code:focus { border-color: var(--accent); }
  #err { color: var(--bad); min-height: 1.4em; font-size: 15px; }
  .shake { animation: shake .35s; }
  @keyframes shake { 20%,60% { transform: translateX(-8px) } 40%,80% { transform: translateX(8px) } }

  /* Trackpad */
  #pad { flex: 1; border-radius: 20px; background: radial-gradient(120% 80% at 50% 0%, #1b2033, var(--panel));
    border: 1px solid var(--line); touch-action: none; position: relative; display: grid; place-items: center; }
  #pad .hint { color: #4c5370; font-size: 14px; text-align: center; line-height: 1.7; pointer-events: none; }
  #pad.active { border-color: #3a4366; }
  .buttons { display: flex; gap: 12px; height: 72px; }
  .buttons button { flex: 1; }
  .btn { border: 1px solid var(--line); background: var(--panel); color: var(--text); font: inherit; font-weight: 600;
    border-radius: 16px; touch-action: none; transition: transform .06s, background .06s; }
  .btn:active, .btn.down { background: var(--panel2); transform: scale(.97); }
  .sens { display: flex; align-items: center; gap: 12px; color: var(--dim); font-size: 13px; padding: 0 4px; }
  .sens input { flex: 1; accent-color: var(--accent); }

  /* Slides */
  #laser { flex: 1; min-height: 120px; border-radius: 20px; border: 1px solid var(--line); touch-action: none;
    background: radial-gradient(120% 80% at 50% 0%, #241a24, var(--panel)); position: relative; overflow: hidden;
    display: grid; place-items: center; transition: border-color .15s; }
  #laser .hint { color: #6b5560; font-size: 14px; text-align: center; line-height: 1.6; pointer-events: none; }
  #laser .hint b { color: #ff6b5e; font-weight: 600; }
  #laser.on { border-color: #ff4b3e88; }
  #laser .dot { position: absolute; width: 22px; height: 22px; margin: -11px 0 0 -11px; border-radius: 50%;
    background: #ff3b30; box-shadow: 0 0 18px 6px #ff3b3088; opacity: 0; transition: opacity .15s; pointer-events: none; }
  #laser.on .dot { opacity: 1; }
  .nav { display: flex; gap: 12px; height: 34%; min-height: 130px; }
  #prev { flex: 1; font-size: 22px; }
  #next { flex: 2; font-size: 30px; border: 0; color: #fff;
    background: linear-gradient(160deg, #6a5cff, #2d9bff); box-shadow: 0 10px 30px #2d6bff40; }
  #next span, #prev span { display: block; font-size: 13px; font-weight: 500; opacity: .75; margin-top: 4px; }
  .exit { height: 50px; font-size: 15px; color: var(--dim); }
  .banner { position: fixed; left: 50%; top: calc(env(safe-area-inset-top) + 56px); transform: translateX(-50%);
    background: #2a2f42; color: var(--text); padding: 8px 14px; border-radius: 999px; font-size: 14px;
    opacity: 0; transition: opacity .2s; pointer-events: none; }
  .banner.show { opacity: 1; }
</style>
</head>
<body>
<header>
  <div class="mark"><svg width="16" height="16" viewBox="0 0 24 24"><path d="M5 3l14 7.5-6.2 1.6L10 18.5z" fill="#fff"/></svg></div>
  <div class="brand">EZControl</div>
  <div class="dot" id="dot"></div>
</header>
<nav class="tabs" id="tabs">
  <button data-mode="trackpad" class="active">Trackpad</button>
  <button data-mode="slides">Slides</button>
</nav>
<main>
  <section id="pair" class="show">
    <h1>Connect to your Mac</h1>
    <p>Enter the 6-digit code shown in the EZControl menu on your Mac.</p>
    <input id="code" inputmode="numeric" pattern="[0-9]*" maxlength="6" autocomplete="one-time-code" placeholder="••••••">
    <div id="err"></div>
  </section>

  <section id="trackpad">
    <div id="pad"><div class="hint">Move with one finger<br>Tap to click · Two-finger tap to right-click<br>Two fingers to scroll · Double-tap &amp; hold to drag</div></div>
    <div class="buttons">
      <button class="btn" data-btn="left">Left</button>
      <button class="btn" data-btn="right">Right</button>
    </div>
    <label class="sens">Speed <input id="sens" type="range" min="0.5" max="3" step="0.1" value="1.4"></label>
  </section>

  <section id="slides">
    <div id="laser"><div class="dot"></div><div class="hint"><b>Laser pointer</b><br>Hold &amp; drag here to point</div></div>
    <div class="nav">
      <button class="btn" id="prev" data-key="prev">◀<span>Previous</span></button>
      <button class="btn" id="next" data-key="next">Next ▶<span>Next slide</span></button>
    </div>
    <button class="btn exit" data-key="escape">Exit presentation</button>
  </section>
</main>
<div class="banner" id="banner"></div>

<script>
(() => {
  const $ = (s) => document.querySelector(s);
  const codeInput = $('#code'), err = $('#err'), dot = $('#dot'), banner = $('#banner');
  let ws = null, authed = false, retry = 1000, pendingCode = null;

  // ---------- connection ----------
  function connect() {
    ws = new WebSocket(`ws://${location.host}/ws`);
    ws.onopen = () => {
      retry = 1000;
      const saved = sessionStorage.getItem('ezcode');
      if (saved) auth(saved);
    };
    ws.onmessage = (ev) => {
      let m; try { m = JSON.parse(ev.data); } catch { return; }
      if (m.t !== 'auth') return;
      if (m.ok) {
        sessionStorage.setItem('ezcode', pendingCode);
        authed = true; dot.classList.add('on'); hideBanner();
        showMode(localStorage.getItem('ezmode') || 'trackpad');
      } else {
        sessionStorage.removeItem('ezcode');
        authed = false; showPair();
        err.textContent = m.locked ? 'Too many attempts. Wait a minute and try again.' : 'Wrong code. Try again.';
        codeInput.value = ''; codeInput.classList.remove('shake'); void codeInput.offsetWidth; codeInput.classList.add('shake');
        codeInput.focus();
      }
    };
    ws.onclose = () => {
      const wasAuthed = authed;
      authed = false; dot.classList.remove('on');
      if (wasAuthed || sessionStorage.getItem('ezcode')) showBanner('Reconnecting…');
      setTimeout(connect, retry);
      retry = Math.min(retry * 1.6, 5000);
    };
  }
  function auth(code) { pendingCode = code; if (ws && ws.readyState === 1) ws.send(JSON.stringify({ t: 'auth', code })); }
  function send(obj) { if (authed && ws && ws.readyState === 1) ws.send(JSON.stringify(obj)); }
  function showBanner(t) { banner.textContent = t; banner.classList.add('show'); }
  function hideBanner() { banner.classList.remove('show'); }

  // ---------- screens ----------
  function showPair() {
    $('#tabs').classList.remove('show');
    for (const s of document.querySelectorAll('section')) s.classList.toggle('show', s.id === 'pair');
  }
  function showMode(mode) {
    localStorage.setItem('ezmode', mode);
    $('#tabs').classList.add('show');
    for (const b of document.querySelectorAll('.tabs button')) b.classList.toggle('active', b.dataset.mode === mode);
    for (const s of document.querySelectorAll('section')) s.classList.toggle('show', s.id === mode);
  }
  for (const b of document.querySelectorAll('.tabs button')) b.onclick = () => showMode(b.dataset.mode);

  codeInput.addEventListener('input', () => {
    codeInput.value = codeInput.value.replace(/\D/g, '').slice(0, 6);
    err.textContent = '';
    if (codeInput.value.length === 6) { auth(codeInput.value); codeInput.blur(); }
  });

  // ---------- trackpad ----------
  const pad = $('#pad'), sens = $('#sens');
  sens.value = localStorage.getItem('ezsens') || sens.value;
  sens.oninput = () => localStorage.setItem('ezsens', sens.value);

  let mdx = 0, mdy = 0, sdx = 0, sdy = 0, ldx = 0, ldy = 0, frame = 0;
  function queue() { if (!frame) frame = requestAnimationFrame(flush); }
  function flush() {
    frame = 0;
    const k = parseFloat(sens.value);
    if (mdx || mdy) { send({ t: 'move', dx: +(mdx * k).toFixed(2), dy: +(mdy * k).toFixed(2) }); mdx = mdy = 0; }
    if (sdx || sdy) { send({ t: 'scroll', dx: Math.round(sdx * 1.5), dy: Math.round(sdy * 1.5) }); sdx = sdy = 0; }
    if (ldx || ldy) { send({ t: 'laser', dx: +(ldx * k * 1.6).toFixed(2), dy: +(ldy * k * 1.6).toFixed(2) }); ldx = ldy = 0; }
  }

  const TAP_MS = 250, DOUBLE_MS = 300, SLOP = 8;
  let g = null;             // current gesture
  let lastTap = { time: 0, x: 0, y: 0, count: 0 };

  function centroid(touches) {
    let x = 0, y = 0;
    for (const t of touches) { x += t.clientX; y += t.clientY; }
    return { x: x / touches.length, y: y / touches.length };
  }

  pad.addEventListener('touchstart', (e) => {
    e.preventDefault();
    const c = centroid(e.touches);
    if (!g) {
      const now = performance.now();
      const nearLast = Math.hypot(c.x - lastTap.x, c.y - lastTap.y) < 40;
      g = { start: now, startX: c.x, startY: c.y, last: c, max: 0, moved: false,
            afterTap: now - lastTap.time < DOUBLE_MS && nearLast, dragging: false };
      pad.classList.add('active');
    }
    g.max = Math.max(g.max, e.touches.length);
    g.last = c;
  }, { passive: false });

  pad.addEventListener('touchmove', (e) => {
    e.preventDefault();
    if (!g) return;
    const c = centroid(e.touches);
    const dx = c.x - g.last.x, dy = c.y - g.last.y;
    g.last = c;
    if (Math.hypot(c.x - g.startX, c.y - g.startY) > SLOP) g.moved = true;
    if (e.touches.length >= 2) { sdx += dx; sdy += dy; queue(); return; }
    if (g.max > 1) return; // lifting from a two-finger gesture
    if (g.afterTap && g.moved && !g.dragging) { g.dragging = true; send({ t: 'btn', b: 'left', down: true }); }
    mdx += dx; mdy += dy; queue();
  }, { passive: false });

  function endTouch(e) {
    e.preventDefault();
    if (!g || e.touches.length > 0) { if (g && e.touches.length) g.last = centroid(e.touches); return; }
    flush();
    const now = performance.now(), quick = now - g.start < TAP_MS;
    if (g.dragging) {
      send({ t: 'btn', b: 'left', down: false });
      lastTap.time = 0;
    } else if (quick && !g.moved && g.max >= 2) {
      send({ t: 'click', b: 'right' });
      lastTap.time = 0;
    } else if (quick && !g.moved) {
      const count = g.afterTap ? Math.min(lastTap.count + 1, 3) : 1;
      send({ t: 'click', b: 'left', n: count });
      lastTap = { time: now, x: g.startX, y: g.startY, count };
    }
    g = null; pad.classList.remove('active');
  }
  pad.addEventListener('touchend', endTouch, { passive: false });
  pad.addEventListener('touchcancel', endTouch, { passive: false });

  // Mouse fallback so the page can be tried from a laptop browser.
  let mouse = null;
  pad.addEventListener('mousedown', (e) => { mouse = { x: e.clientX, y: e.clientY, moved: false }; });
  window.addEventListener('mousemove', (e) => {
    if (!mouse) return;
    const dx = e.clientX - mouse.x, dy = e.clientY - mouse.y;
    mouse.x = e.clientX; mouse.y = e.clientY;
    if (dx || dy) { mouse.moved = true; mdx += dx; mdy += dy; queue(); }
  });
  window.addEventListener('mouseup', () => { if (mouse && !mouse.moved) send({ t: 'click', b: 'left' }); mouse = null; });
  pad.addEventListener('wheel', (e) => { e.preventDefault(); sdx -= e.deltaX; sdy -= e.deltaY; queue(); }, { passive: false });
  pad.addEventListener('contextmenu', (e) => { e.preventDefault(); send({ t: 'click', b: 'right' }); });

  // Hold-able Left / Right buttons.
  const buttonReleasers = [];
  for (const b of document.querySelectorAll('[data-btn]')) {
    let down = false;
    const up = () => { if (!down) return; down = false; b.classList.remove('down'); send({ t: 'btn', b: b.dataset.btn, down: false }); };
    b.addEventListener('pointerdown', (e) => {
      e.preventDefault(); down = true; b.classList.add('down');
      if (navigator.vibrate) navigator.vibrate(8);
      send({ t: 'btn', b: b.dataset.btn, down: true });
    });
    b.addEventListener('pointerup', up); b.addEventListener('pointercancel', up); b.addEventListener('pointerleave', up);
    buttonReleasers.push(up);
    b.addEventListener('contextmenu', (e) => e.preventDefault());
  }

  // ---------- slides ----------
  function slideKey(k) { if (navigator.vibrate) navigator.vibrate(12); send({ t: 'key', k }); }
  for (const b of document.querySelectorAll('[data-key]')) b.addEventListener('click', () => slideKey(b.dataset.key));

  // Laser: hold to show the red dot on the Mac, drag to move it, lift to hide it.
  const laser = $('#laser'), laserDot = laser.querySelector('.dot');
  let lp = null;
  function laserStart(x, y) {
    lp = { x, y }; placeDot(x, y); laser.classList.add('on');
    if (navigator.vibrate) navigator.vibrate(8);
    send({ t: 'laser', on: true });
  }
  function laserMove(x, y) {
    if (!lp) return;
    ldx += x - lp.x; ldy += y - lp.y; lp = { x, y }; placeDot(x, y); queue();
  }
  function laserEnd() {
    if (!lp) return;
    lp = null; flush(); laser.classList.remove('on');
    send({ t: 'laser', on: false });
  }
  function placeDot(x, y) {
    const r = laser.getBoundingClientRect();
    laserDot.style.left = (x - r.left) + 'px'; laserDot.style.top = (y - r.top) + 'px';
  }
  laser.addEventListener('touchstart', (e) => { e.preventDefault(); const t = e.touches[0]; if (!lp) laserStart(t.clientX, t.clientY); }, { passive: false });
  laser.addEventListener('touchmove', (e) => { e.preventDefault(); const t = e.touches[0]; laserMove(t.clientX, t.clientY); }, { passive: false });
  laser.addEventListener('touchend', (e) => { e.preventDefault(); if (e.touches.length === 0) laserEnd(); }, { passive: false });
  laser.addEventListener('touchcancel', laserEnd);
  laser.addEventListener('mousedown', (e) => laserStart(e.clientX, e.clientY));
  window.addEventListener('mousemove', (e) => laserMove(e.clientX, e.clientY));
  window.addEventListener('mouseup', laserEnd);

  // Never leave anything held on the Mac when the phone locks, switches apps or reloads.
  function releaseAll() {
    for (const up of buttonReleasers) up();
    if (g && g.dragging) send({ t: 'btn', b: 'left', down: false });
    g = null; pad.classList.remove('active');
    laserEnd();
  }
  document.addEventListener('visibilitychange', () => { if (document.hidden) releaseAll(); });
  window.addEventListener('pagehide', releaseAll);
  document.addEventListener('gesturestart', (e) => e.preventDefault());

  connect();
  if (!sessionStorage.getItem('ezcode')) codeInput.focus();
})();
</script>
</body>
</html>
"""#
}
