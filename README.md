<div align="center">
    <img src="docs/logo-dark.png" alt="EZControl logo" width="120">
    <h1>EZControl</h1>
</div>

<p align="center">
    <em>Turn your phone into a trackpad and slide remote for your Mac, EZ-ly.</em>
</p>

<p align="center">
    <a href="https://github.com/ricardoyang00/ezcontrol/releases"><img src="https://img.shields.io/github/v/release/ricardoyang00/ezcontrol?include_prereleases&style=flat-square&label=release&color=22c55e" alt="Latest release" /></a>
    <img src="https://img.shields.io/badge/macOS-13%2B-0A84FF?style=flat-square&logo=apple&logoColor=white" alt="macOS 13 or later" />
    <a href="https://github.com/ricardoyang00/homebrew-tap"><img src="https://img.shields.io/badge/Homebrew-cask-FBB040?style=flat-square&logo=homebrew&logoColor=white" alt="Homebrew cask" /></a>
    <a href="https://youtu.be/s_LGPrGe6Cg"><img src="https://img.shields.io/badge/demo-watch-FF0000?style=flat-square&logo=youtube&logoColor=white" alt="Watch the demo on YouTube" /></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-A855F7?style=flat-square" alt="License: MIT" /></a>
</p>

<div align="center">
    <img src=".github/assets/ezcontrol-overview.gif" width="800" alt="EZControl overview: an iPhone pairs with the Mac, zooms Google Earth, and drives a slideshow with the laser pointer">
</div>

## What is EZControl?

A macOS menu-bar app that turns your phone into a trackpad and slide remote for your Mac, with no app to install. Flip the switch, scan the QR code, enter the 6-digit code, and your phone's browser becomes:
- a full Mac-style trackpad: tap to click, two-finger scrolling with momentum, pinch to zoom, rotate, three- and four-finger swipes, and three-finger drag, all following your Mac's own Trackpad settings;
- a presentation remote with big Next and Previous buttons and a red laser pointer that moves the cursor across your slides.

It works over your local Wi‑Fi with iPhone, Android or any tablet. Its liquid-glass look follows macOS light and dark mode.

## Showcase

<p align="center">
    <a href="https://youtu.be/s_LGPrGe6Cg"><img src=".github/assets/ezcontrol-demo.png" width="800" alt="EZControl demo video: click to watch on YouTube"></a>
</p>

<table>
<tr>
<td width="870" align="center"><img src=".github/assets/ezcontrol-connect.gif" width="600" alt="Connecting: typing the 6-digit code on the phone while the Mac shows the pairing code and QR"><br><sub><b>Connect</b> — scan the QR code, type the 6-digit code, and the phone becomes a trackpad</sub></td>
</tr>
<tr>
<td width="870" align="center"><img src=".github/assets/ezcontrol-trackpad.gif" width="800" alt="Trackpad: spinning and pinch-zooming Google Earth from the phone"><br><sub><b>Trackpad</b> — move, click, scroll with momentum, pinch to zoom and swipe, following your Mac's own Trackpad settings</sub></td>
</tr>
<tr>
<td width="870" align="center"><img src=".github/assets/ezcontrol-slides.gif" width="800" alt="Slides: pressing Next and pointing with the laser from the phone"><br><sub><b>Slide Remote</b> — big Next and Previous buttons, plus a laser pointer drawn above full-screen slides</sub></td>
</tr>
</table>

## Quick Install

With [Homebrew](https://brew.sh):

```sh
brew install --cask ricardoyang00/tap/ezcontrol
```

Or download `EZControl.dmg` from [Releases](https://github.com/ricardoyang00/ezcontrol/releases), drag EZControl to Applications, and run:

```sh
xattr -dr com.apple.quarantine /Applications/EZControl.app
```

> EZControl isn't notarized by Apple, so macOS blocks it on first launch unless you remove the quarantine flag. Homebrew does this for you. You can also open it once via **System Settings → Privacy & Security → Open Anyway**.

Then open EZControl and allow it in **System Settings → Privacy & Security → Accessibility** so it can move the pointer. Requires macOS 13 Ventura or later, on Apple Silicon or Intel.

EZControl keeps itself up to date: it checks for new versions daily and installs them with one click (or automatically, if you turn that on in Settings).

## Features

### Trackpad
Works like a Mac trackpad and follows **System Settings → Trackpad** (and Accessibility's three-finger drag), so it does what your own trackpad does. Change a setting on the Mac and the phone picks it up within a couple of seconds.
- One finger moves the pointer, with acceleration and a speed slider
- Tap to click, double-tap to double-click, two-finger tap (or a corner tap, if set) to right-click
- Two-finger scrolling with momentum, natural scrolling and an option to reverse it
- Pinch to zoom, two-finger rotate, two-finger double-tap for smart zoom
- Three-finger tap to Look Up, if set
- Swipe between pages, swipe between full-screen apps and Spaces, Mission Control and App Exposé, using the same three- or four-finger swipes you set on the Mac
- Pinch with thumb and three fingers for Launchpad/Apps; spread them for Show Desktop
- Three-finger drag if it's on; otherwise double-tap and hold to drag, with drag lock if set
- Hold-able Left and Right buttons

The phone can't be pressed down like a real trackpad, so tapping always clicks and two-finger tap always right-clicks.

### Slide Remote
- Big **Next** and **Previous** buttons, plus **Exit**. They work in Keynote, PowerPoint, Google Slides and Preview.
- **Laser pointer**: hold and drag to move the cursor with a laser dot on it, drawn above full-screen presentations. Pick its color in Settings: red (default), green, blue, purple, orange, pink, or any hex code.

### Menu Bar & Pairing
- One switch turns control on or off, and the menu-bar icon turns blue while it's on
- Pair by scanning a QR code and entering a 6-digit code
- Shows how many devices are connected
- Optionally keep the same code, so phones reconnect without retyping it

### Appearance
- Light liquid-glass design in the brand palette
- **Theme** and **Logo** can each be set to System, Light or Dark (System is the default)
- Phones on System follow their own light or dark mode

### Settings
- **General:** open at login, turn on when EZControl opens
- **Network:** custom port (default `8765`)

### Updates
- Built-in auto-updates powered by [Sparkle](https://sparkle-project.org), with **Check for Updates…** in Settings and the menu-bar menu
- Optionally download and install updates automatically
- Updates are cryptographically signed, and your Accessibility permission carries over

### Privacy & Security
- Runs only on your local network, and the server is up only while control is on
- Input is ignored until a phone pairs. Too many wrong codes lock pairing for 60 seconds.
- Held mouse buttons are released if a phone disconnects mid-press
- Traffic is plain HTTP on your LAN. Use it on networks you trust.

## Development

Only the [Xcode Command Line Tools](https://developer.apple.com/xcode/resources/) are required (`xcode-select --install`). Full Xcode isn't needed.

```sh
./scripts/build-app.sh          # build, sign and bundle → build/EZControl.app
open build/EZControl.app
./scripts/test.sh               # swift-testing suite (works without Xcode)
```

On first use, allow EZControl in **System Settings → Privacy & Security → Accessibility** so it can move the pointer. `build-app.sh` signs with your Apple Development certificate when you have one, so the permission survives rebuilds.

| Path | Purpose |
|---|---|
| `Sources/EZControlCore/` | Pairing, protocol, HTTP/WebSocket server, phone page (`WebPage.swift`), settings, theme, logo geometry |
| `Sources/EZControl/` | Menu bar app, popover and settings UI, CGEvent mouse/keyboard injection, laser overlay, icon renderer |
| `Tests/EZControlCoreTests/` | Unit and loopback integration tests |
| `docs/specs`, `docs/plans` | Design spec and implementation plan |

## Deployment

Releases are built and published by GitHub Actions, with no Apple Developer Program membership required.

### One-time setup

1. Create the release secrets locally. They're stored in `~/.config/ezcontrol/` and never committed:
   ```sh
   ./scripts/setup-release-keys.sh
   ```
   This creates:
   - a Sparkle EdDSA key, which signs updates (its public key is in `Resources/Info.plist`);
   - a self-signed **EZControl Release Signing** certificate, which gives the app a stable code signature so users keep their Accessibility permission across updates.

   > **Back up `~/.config/ezcontrol/`** (e.g. in a password manager). Without those keys, existing users can't auto-update to new builds.

2. Copy them into the repo's GitHub Actions secrets, and add `TAP_TOKEN`: a [fine-grained token](https://github.com/settings/personal-access-tokens/new) limited to `homebrew-tap`, with **Contents: Read and write**. This needs the [GitHub CLI](https://cli.github.com) logged in (`brew install gh && gh auth login`):
   ```sh
   ./scripts/upload-release-secrets.sh
   ```

### Releasing

From an up-to-date `main`:

```sh
./scripts/tag-release.sh <version>
```

This runs the tests and pushes the `v<version>` tag. The [Release workflow](.github/workflows/release.yml) then:
1. builds a universal (Apple Silicon and Intel) `EZControl.app` with the version stamped in, signed with the release certificate;
2. packages `EZControl.dmg`, signs it for Sparkle, and writes `appcast.xml`;
3. creates the GitHub release with the DMG and appcast attached (the app reads `releases/latest/download/appcast.xml`);
4. updates `Casks/ezcontrol.rb` in [ricardoyang00/homebrew-tap](https://github.com/ricardoyang00/homebrew-tap) (`auto_updates true`, so the app updates itself).

To test a release without publishing, run the workflow from the **Actions** tab (**Run workflow**). It builds everything and attaches the DMG as an artifact. Locally, `./scripts/release.sh <version> --dry-run` does the same.

The app isn't notarized, so the cask clears the quarantine flag after install. Manual DMG installs need the `xattr` step from [Quick Install](#quick-install).

## License

[MIT](LICENSE) © Ricardo Yang
