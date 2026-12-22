# Horizon on iOS/iPadOS — feasibility (checked 2026-12-22)

## Short answer
Yes — community ports already run Horizon natively on iPhone/iPad.
Official Horizon: no iOS build (Android/iOS/browser = long-term goals).
But unofficial ports exist and are sideloadable today.

## Route 1 — Ferrite (razlua/horizon-ios) ⭐ try this first
- Native Rust engine compiled for iOS, draws straight to Metal, no Java/JIT.
- iOS 16+, A11+ (iPhone 8/X up), Developer Mode on. Tested on iPhone 17.
- Touch controls (rearrangeable), 120Hz ProMotion, singleplayer + servers.
- Needs Microsoft account owning Java Edition; first launch ~520MB Wi-Fi
  (downloads your own Minecraft copy from Mojang; no assets bundled).
- Install: Sideloadly, or AltStore/SideStore source:
  `https://raw.githubusercontent.com/razlua/horizon-ios/ios-port/altstore-source.json`
- Repo: https://github.com/razlua/horizon-ios
- Free Apple ID sideloading: refresh every 7 days (AltStore/SideStore auto-refresh),
  max 3 sideloaded apps. Paid dev account: 1 year.

## Route 2 — Kelly-Inc/horizon-ios
- Native Metal + SwiftUI launcher, iOS/iPadOS 16+, unsigned IPA artifacts
  from GitHub workflow builds (`Horizon-game-unsigned.ipa`), sign/sideload yourself.
- Build needs Mac + Xcode 26 + Rust iOS target + XcodeGen.
- Repo: https://github.com/Kelly-Inc/horizon-ios

## Route 3 — Horizon PE (Starling-based fork)
- iOS 15+, ~2GB free, IPA via SideStore/AltStore/Sideloadly/LiveContainer,
  Microsoft/Ely.by sign-in or offline. Newer/less proven than Ferrite.

## Route 4 — Browser (WASM) — open on iPhone today, with caveats
- https://horizon.rccpr.tech — fork preview, verified live 2026-12-22:
  "Runs in your browser, on your own copy of the game."
- Needs the folder the desktop Horizon launcher prepared from your 26.3 copy,
  plus keyboard+mouse (WASD + arrows). On iPhone: Safari file picker + no
  keyboard/mouse makes this impractical for actual play; iPad + keyboard/trackpad
  is the plausible setup. Safari WebGPU/WASM limits may bite.

## Route 5 — Port it ourselves
- Engine: Rust `aarch64-apple-ios`, wgpu Metal backend (or MoltenVK via
  vulkan-portability), winit UIApplicationMain, touch controls, increased-memory
  entitlement. Ferrite proves this works; redoing it = weeks, and linking iOS
  apps needs macOS/Xcode (GitHub macOS runners work, as Ferrite does).
- JIT: not needed — native Rust, no JVM. (Java-based launchers like Pojav need
  JIT entitlements; Horizon doesn't.)
- Sideloading limits apply regardless: 7-day refresh free Apple ID.

## Recommendation
Install Ferrite via SideStore/AltStore source above. Keep our launcher PWA
for guest/settings/downloads. If Ferrite breaks on iOS 26/27, fall back to
Kelly-Inc IPA or browser preview on iPad.
