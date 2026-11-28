// The phone controller page. Self-contained (no external requests) so it works offline on the LAN.
public enum WebPage {
    static let darkTheme = """
    --bg: #000000; --bg-grad: linear-gradient(165deg, #05060f 0%, #0a0d24 60%, #000000 100%);
    --b1: .38; --b2: .55; --b3: .25;
    --text: #ffffff; --dim: rgba(255, 255, 255, .55); --accent: #7e89e6; --hint: rgba(126, 137, 230, .7);
    --glass: rgba(255, 255, 255, .07); --glass-hi: rgba(255, 255, 255, .16); --rim: rgba(255, 255, 255, .14);
    --sheen: rgba(255, 255, 255, .10); --dot-off: rgba(255, 255, 255, .22);
    --lift: inset 0 1px 0 rgba(255,255,255,.16), 0 10px 30px rgba(0,0,0,.45);
    """
    static let darkLogo = """
    --mark-bg: linear-gradient(150deg, #1a1d3a, #000000); --mark-fg: #ffffff;
    --mark-glow: 0 0 0 1px rgba(255,255,255,.18), 0 0 14px rgba(126,137,230,.7);
    """

    public static let html = #"""
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="theme-color" content="#ffffff">
<title>EZControl</title>
<style>
  /* Liquid-glass theme. Palette: #ffffff #7e89e6 #2537d5 #000000. Light by default; dark via
     data-theme="dark" or the phone's own dark mode when the Mac's setting is "system". */
  :root {
    --white: #ffffff; --peri: #7e89e6; --royal: #2537d5; --black: #000000;
    --bad: #d6223a; --laser: #ff3b30;
    --bg: var(--white); --bg-grad: linear-gradient(165deg, var(--white) 0%, #f4f5ff 55%, #eceeff 100%);
    --b1: .45; --b2: .22; --b3: .30;
    --text: var(--black); --dim: rgba(0, 0, 0, .48); --accent: var(--royal); --hint: rgba(37, 55, 213, .5);
    --glass: rgba(255, 255, 255, .52); --glass-hi: rgba(255, 255, 255, .78); --rim: rgba(255, 255, 255, .9);
    --sheen: rgba(255, 255, 255, .55); --dot-off: rgba(0, 0, 0, .18);
    --lift: inset 0 1px 0 rgba(255,255,255,.95), inset 0 -1px 0 rgba(37,55,213,.06), 0 10px 30px rgba(37,55,213,.12);
    --neon: 0 0 0 1px rgba(126,137,230,.55), 0 0 18px rgba(126,137,230,.55), 0 12px 34px rgba(37,55,213,.38);
    /* Logo (independent of the theme) */
    --mark-bg: linear-gradient(150deg, var(--white), #e3e6ff); --mark-fg: var(--royal);
    --mark-glow: 0 0 0 1px rgba(255,255,255,.9), 0 0 14px rgba(126,137,230,.6);
  }
  :root[data-theme="dark"] { \#(darkTheme) }
  @media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) { \#(darkTheme) } }
  :root[data-logo="dark"] { \#(darkLogo) }
  @media (prefers-color-scheme: dark) { :root:not([data-logo="light"]) { \#(darkLogo) } }

  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
  html, body { margin: 0; height: 100%; background: var(--bg); color: var(--text);
    font: 16px/1.35 -apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", Roboto, sans-serif;
    overscroll-behavior: none; -webkit-user-select: none; user-select: none; -webkit-touch-callout: none; }
  body { position: fixed; inset: 0; display: flex; flex-direction: column;
    padding: env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left); }

  /* Soft neon light behind the glass */
  .bg { position: fixed; inset: 0; z-index: -1; overflow: hidden; background: var(--bg-grad); }
  .bg i { position: absolute; border-radius: 50%; filter: blur(64px); animation: drift 20s ease-in-out infinite alternate; }
  .bg i:nth-child(1) { width: 70vmax; height: 70vmax; background: var(--peri); opacity: var(--b1); top: -32vmax; left: -28vmax; }
  .bg i:nth-child(2) { width: 55vmax; height: 55vmax; background: var(--royal); opacity: var(--b2); bottom: -28vmax; right: -24vmax; animation-duration: 26s; }
  .bg i:nth-child(3) { width: 32vmax; height: 32vmax; background: var(--peri); opacity: var(--b3); top: 42%; right: -12vmax; animation-duration: 31s; }
  @keyframes drift { to { transform: translate(6vmax, 4vmax) scale(1.08); } }
  @media (prefers-reduced-motion: reduce) { .bg i { animation: none; } }

  /* Glass surfaces */
  .tabs, #code, #pad, #laser, .btn, .banner {
    background: var(--glass); border: 1px solid var(--rim); box-shadow: var(--lift);
    -webkit-backdrop-filter: blur(24px) saturate(180%); backdrop-filter: blur(24px) saturate(180%); }

  header { display: flex; align-items: center; gap: 10px; padding: 12px 16px; }
  .mark { width: 30px; height: 30px; border-radius: 9px; flex: none; display: grid; place-items: center;
    background: var(--mark-bg); color: var(--mark-fg); box-shadow: var(--mark-glow); }
  .brand { font-weight: 700; letter-spacing: -.02em; }
  .dot { width: 9px; height: 9px; border-radius: 50%; background: var(--dot-off); margin-left: auto; transition: all .25s; }
  .dot.on { background: var(--accent); box-shadow: 0 0 0 3px rgba(126,137,230,.25), 0 0 12px var(--peri); }

  .tabs { display: none; margin: 0 16px 12px; padding: 4px; border-radius: 14px; }
  .tabs.show { display: flex; }
  .tabs button { flex: 1; border: 0; background: none; color: var(--dim); font: inherit; font-weight: 600;
    padding: 9px; border-radius: 10px; transition: all .2s; }
  .tabs button.active { background: var(--glass-hi); color: var(--accent);
    box-shadow: 0 0 0 1px rgba(126,137,230,.35), 0 4px 14px rgba(37,55,213,.18); }
  main { flex: 1; display: flex; min-height: 0; padding: 0 16px 16px; }
  section { display: none; flex: 1; flex-direction: column; gap: 12px; min-height: 0; }
  section.show { display: flex; }

  /* Pairing */
  #pair { justify-content: center; align-items: center; text-align: center; gap: 18px; padding-bottom: 12vh; }
  #pair h1 { font-size: 24px; margin: 0; letter-spacing: -.03em; }
  #pair p { margin: 0; color: var(--dim); max-width: 280px; }
  #code { width: 264px; font: 650 40px/1 ui-monospace, "SF Mono", Menlo, monospace; letter-spacing: .3em;
    text-align: center; padding: 16px 0 16px .3em; color: var(--accent); border-radius: 18px; outline: none;
    -webkit-user-select: text; user-select: text; transition: box-shadow .2s; }
  #code::placeholder { color: var(--hint); opacity: .5; }
  #code:focus { box-shadow: var(--lift), var(--neon); }
  #err { color: var(--bad); min-height: 1.4em; font-size: 15px; }
  .shake { animation: shake .35s; }
  @keyframes shake { 20%,60% { transform: translateX(-8px) } 40%,80% { transform: translateX(8px) } }

  /* Trackpad */
  #pad { flex: 1; border-radius: 24px; touch-action: none; position: relative; display: grid; place-items: center; transition: box-shadow .2s; }
  #pad .hint { color: var(--hint); font-size: 14px; text-align: center; line-height: 1.7; pointer-events: none; }
  #pad.active { box-shadow: var(--lift), var(--neon); }
  .buttons { display: flex; gap: 12px; height: 72px; }
  .buttons button { flex: 1; }
  .btn { color: var(--text); font: inherit; font-weight: 600; border-radius: 18px; touch-action: none;
    position: relative; overflow: hidden; transition: transform .08s, box-shadow .15s; }
  .btn::before { content: ""; position: absolute; inset: 0 0 50% 0; pointer-events: none;
    background: linear-gradient(to bottom, var(--sheen), transparent); }
  .btn:active, .btn.down { transform: scale(.97); box-shadow: var(--lift), var(--neon); color: var(--accent); }
  .sens { display: flex; align-items: center; gap: 12px; color: var(--dim); font-size: 13px; padding: 0 4px; }
  .sens input { flex: 1; accent-color: var(--accent); }

  /* Slides */
  #laser { flex: 1; min-height: 120px; border-radius: 24px; touch-action: none; position: relative; overflow: hidden;
    display: grid; place-items: center; transition: box-shadow .2s; }
  #laser .hint { color: var(--dim); font-size: 14px; text-align: center; line-height: 1.6; pointer-events: none; }
  #laser .hint b { color: var(--accent); font-weight: 650; }
  #laser.on { box-shadow: var(--lift), 0 0 0 1px rgba(255,59,48,.5), 0 0 18px rgba(255,59,48,.35); }
  #laser .dot { position: absolute; width: 22px; height: 22px; margin: -11px 0 0 -11px; border-radius: 50%;
    background: radial-gradient(circle, var(--white) 0 22%, var(--laser) 45%, #ff6b5e 100%);
    box-shadow: 0 0 22px 8px rgba(255,59,48,.6); opacity: 0; transition: opacity .15s; pointer-events: none; }
  #laser.on .dot { opacity: 1; }
  .nav { display: flex; gap: 12px; height: 34%; min-height: 130px; }
  #prev { flex: 1; font-size: 22px; color: var(--accent); }
  #prev span { color: var(--text); }
  #next { flex: 2; font-size: 30px; color: var(--white); border-color: rgba(255,255,255,.4);
    background: linear-gradient(150deg, var(--peri), var(--royal)); box-shadow: var(--neon), inset 0 1px 0 rgba(255,255,255,.5); }
  #next:active { color: var(--white); }
  #next span, #prev span { display: block; font-size: 13px; font-weight: 500; opacity: .75; margin-top: 4px; }
  .exit { height: 50px; font-size: 15px; color: var(--dim); }
  .banner { position: fixed; left: 50%; top: calc(env(safe-area-inset-top) + 58px); transform: translateX(-50%);
    color: var(--accent); font-weight: 600; padding: 8px 16px; border-radius: 999px; font-size: 14px;
    opacity: 0; transition: opacity .2s; pointer-events: none; }
  .banner.show { opacity: 1; }
</style>
</head>
<body>
<div class="bg"><i></i><i></i><i></i></div>
<header>
  <div class="mark"><svg width="18" height="18" viewBox="-2.6 0 24 24"><path d="M4 10.5V22.3l3.1-2.7 2.2 4.1 1.8-.8-2.2-4.1 4.2-.2z" fill="currentColor"/><path d="M6.55 5.07A6 6 0 0 1 9.89 11.62M8.26 1.45A10 10 0 0 1 13.82 12.37" stroke="currentColor" stroke-opacity=".8" stroke-width="2.2" stroke-linecap="round" fill="none"/></svg></div>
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
      if (m.t === 'theme') { applyTheme(m.ui, m.logo); return; }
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
  // Theme from the Mac: "system" follows this phone's own appearance.
  const darkMQ = matchMedia('(prefers-color-scheme: dark)');
  function applyTheme(ui, logo) {
    const root = document.documentElement;
    for (const [attr, v] of [['theme', ui], ['logo', logo]]) {
      if (v === 'light' || v === 'dark') root.dataset[attr] = v; else delete root.dataset[attr];
    }
    localStorage.setItem('eztheme', JSON.stringify({ ui, logo }));
    updateThemeColor();
  }
  function updateThemeColor() {
    const t = document.documentElement.dataset.theme;
    const dark = t ? t === 'dark' : darkMQ.matches;
    document.querySelector('meta[name="theme-color"]').content = dark ? '#000000' : '#ffffff';
  }
  darkMQ.addEventListener('change', updateThemeColor);
  try { const t = JSON.parse(localStorage.getItem('eztheme')); if (t) applyTheme(t.ui, t.logo); } catch {}
  updateThemeColor();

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
    if (ldx || ldy) { send({ t: 'laser', dx: +(ldx * k).toFixed(2), dy: +(ldy * k).toFixed(2) }); ldx = ldy = 0; }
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
