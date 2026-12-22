# Getting the .ipa — read this first

**There is no .ipa file inside this zip, on purpose.** A real iOS app binary
can only be produced by Apple's toolchain (Xcode + iOS SDK on macOS).
This project was built in a Linux VM; local cross-compile was attempted and
is impossible here:

- `swiftc` / `xcodebuild` / `xcrun`: not present, and Apple does not ship
  them for Linux. SwiftUI + the iOS SDK exist only inside Xcode on macOS.
- `clang` exists, but without the iOS SDK headers/frameworks and Apple's
  linker/signing tools it cannot produce an installable `.app`, let alone
  an `.ipa`. Anything zipped up and renamed `.ipa` here would be a fake
  that AltStore/SideStore would reject — so we didn't ship one.

## The real route: GitHub Actions builds it for you (free, no Mac)

This zip includes `.github/workflows/build-ipa.yml`, which runs on a
GitHub-hosted **macOS runner** with real Xcode and produces a genuine
**unsigned** `HorizonLauncher-unsigned.ipa`:

1. Create a GitHub repo and push the **contents of `horizon-launcher/`**
   as the repo root (so `.github/workflows/build-ipa.yml` is at the top).
2. Repo → **Actions** → **Build unsigned IPA** → **Run workflow**.
3. Wait for the green check (~5–10 min), open the run, download the
   **HorizonLauncher-unsigned-ipa** artifact, unzip it → `HorizonLauncher-unsigned.ipa`.
   (Or push a tag like `v2.0` and the IPA attaches to a GitHub Release.)
4. Install it with **AltStore / SideStore / Sideloadly**. Unsigned is
   normal for sideloading: those tools re-sign the app with your Apple ID.
   Free Apple ID = refresh every 7 days, max 3 sideloaded apps.
   Paid developer account = 1 year.

The workflow verifies the built executable is a real Mach-O binary
(`file HorizonLauncher.app/HorizonLauncher`) before packaging, so a
green run means a real app, not a placeholder.

## Other routes

- **Own a Mac?** `brew install xcodegen && cd ios && xcodegen && open
  HorizonLauncher.xcodeproj`, sign with your Apple ID in Xcode, run on
  device. For an unsigned IPA: Product → Archive with signing disabled,
  or reuse the workflow's `xcodebuild` + `Payload/` zip steps locally.
- **No GitHub?** Any macOS CI (Codemagic, Bitrise, Xcode Cloud) can run
  the same `xcodebuild CODE_SIGNING_ALLOWED=NO` + zip-`Payload/` steps.
- **Right now, no build at all:** use the PWA (`pwa/`, Safari → Add to
  Home Screen) — same screens/features, works today on iOS/iPadOS 26/27.

## Honest limits

- The SwiftUI code is syntax-reviewed but **not compiler-verified** until
  the first Actions run (no Xcode in the build VM). If the workflow fails,
  the `xcodebuild.log` step shows the exact Swift error — send it back and
  it gets fixed.
- Deployment target is iOS 26.0, iPhone + iPad, so it runs on iOS/iPadOS
  26 and 27. It will not install on iOS 25 or older.
- The launcher does not run the Horizon engine on iOS (no official iOS
  build). For gameplay use the Ferrite port — see IOS-FEASIBILITY.md.
