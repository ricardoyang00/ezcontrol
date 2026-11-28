# EZControl — Design Spec

## What it is
A macOS menu-bar app that turns any phone/tablet browser on the same Wi‑Fi into a
trackpad or a slide clicker for the Mac. No app install on the phone.

## User flow
1. User clicks the EZControl icon in the menu bar → control turns **on**; icon turns
   from monochrome (template) to **green**; a popover opens showing:
   - a 6‑digit pairing code (e.g. `482 913`)
   - the URL `http://<mac-lan-ip>:8765`
   - a QR code for that URL
2. On the phone, user opens the URL (or scans QR), types the 6‑digit code.
3. Phone shows the controller with two modes (tabs): **Trackpad** and **Slides**.
4. Clicking the menu-bar icon again turns control **off**: server stops, all phones
   disconnect, icon returns to monochrome. A new code is generated on every enable.
5. Right‑click (or ctrl‑click) the icon → menu: "Show Pairing Info", "Quit EZControl".

## Phone UI
- **Pairing screen:** big numeric input (inputmode=numeric, 6 digits), auto-submits on
  6th digit, shows "Wrong code" shake on failure. Code stored in `sessionStorage` to
  reconnect automatically after a dropped socket.
- **Trackpad mode:**
  - one‑finger drag → move cursor (relative, with acceleration)
  - tap → left click; two‑finger tap → right click; double tap → double click
  - two‑finger drag → scroll
  - double‑tap‑and‑hold then drag → drag (left button held)
  - bottom bar: **Left** and **Right** buttons (press/hold = mouse down/up)
  - sensitivity slider (0.5×–3×), stored in `localStorage`
- **Slides mode:** two huge buttons **◀ Previous** / **Next ▶** (Next is larger),
  plus small buttons **Black screen** (`B`) and **Exit** (`Esc`). Swiping left/right
  anywhere also triggers next/previous.
- Dark, minimal, full-height, no zoom, works one-handed on iOS Safari and Android Chrome.

## Mac behavior
- Mouse/scroll/keys injected with `CGEvent`. Requires **Accessibility** permission;
  on first enable, if not trusted, prompt via `AXIsProcessTrustedWithOptions` and show
  "Grant Accessibility access" in the popover.
- Next/previous slide = Right/Left arrow key (works in Keynote, PowerPoint, Google
  Slides, PDF Preview).
- Cursor clamped to the union of display bounds.

## Security
- Server only runs while enabled. Every WebSocket connection must send the correct code
  before any input message is honored; otherwise messages are ignored.
- 5 wrong codes on one connection → connection closed. 10 wrong codes total within the
  current session → pairing locked for 60 s.
- Plain HTTP on LAN (acceptable for this use; documented in README).

## Logo
Simple modern macOS icon: rounded-square (squircle) with an indigo→blue gradient, a white
cursor arrow with two small "signal" arcs. Menu bar glyph: the same arrow + arcs as a
monochrome template image; tinted green when active.

## Out of scope
Keyboard text input, multiple-monitor selection, HTTPS, launch-at-login, App Store.
