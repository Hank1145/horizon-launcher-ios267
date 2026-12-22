# Horizon Launcher — iOS / iPadOS 26 & 27 (v2.0)

Launcher for **Horizon** (Minecraft: Java Edition rewritten in Rust, playhorizon.dev).
NAS-homepage style: liquid-glass cards, spring entrances/presses, drifting
aurora, theme/accent/background customization.

## Screens (PWA + SwiftUI parity)
- **Play** — active account hero, quick actions, honest engine status
- **Accounts** — multiple temporary guests (1/7/30-day expiry, deterministic
  offline UUID, switch/delete), Microsoft note (no password fields, ever)
- **Versions** — live `horizon-rust/horizon` GitHub releases, Linux/Windows/
  macOS/all asset filter, **download with real progress bar**, history
- **Mods** — toggle/add/delete mod entries (Rust→WASM mod list, profile-synced)
- **Servers** — saved servers, HTTPS reachability ping with ms, join handoff
- **Skins** — 16×16 face painter, presets, randomize, PNG export/share
- **Settings** — theme, 8 accents, animated backgrounds, animations/haptics
  toggles, channel, Minecraft 26.x/27.x, RAM, resolution, Java path, launch
  args, profile export/import (PWA) / export+share (native), full reset
- **Logs** — persistent, copy/clear
- **About** — Ferrite iOS port link, IPA explanation, replay onboarding
- **Onboarding** — 4-page springy intro on first launch

## 1. PWA — use on iPhone/iPad today
Host `pwa/` anywhere HTTPS, open in Safari, Share → **Add to Home Screen**.
Works offline after first load (guest/settings/mods/servers/skins);
release checks and downloads need network.

## 2. Native SwiftUI app — `ios/`
Complete source, deployment target iOS 26.0, iPhone + iPad, app icon
included. Build on a Mac:
```
brew install xcodegen
cd ios && xcodegen && open HorizonLauncher.xcodeproj
```

## 3. The .ipa — read IPA.md
No fake IPA in this zip: a real one needs Xcode/macOS, unavailable in the
Linux build VM (attempt documented in IPA.md). Instead,
`.github/workflows/build-ipa.yml` builds a **real unsigned IPA** on a
GitHub macOS runner: push this folder to a repo → Actions → Run workflow →
download artifact → install via AltStore/SideStore/Sideloadly (they re-sign
with your Apple ID; free ID refreshes every 7 days).

## Honest limits
- **Horizon has no official iOS/iPadOS engine build.** This launcher manages
  accounts/downloads/mods/servers/settings; gameplay on iOS is via the
  Ferrite community port (IOS-FEASIBILITY.md). Downloaded builds are desktop.
- Guests are offline-only: no online-mode servers, no Microsoft features.
- Swift code is syntax-reviewed, not compiler-verified until the first
  GitHub Actions / Xcode build. PWA JS is syntax-checked and served locally.
- GitHub API unauthenticated rate limit (60/hr/IP) can temporarily block
  release checks; UI falls back to playhorizon.dev/releases.
