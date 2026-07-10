# TimeBlock — Windows PC Handoff (sideload setup)

> Give this file to Claude on the Windows PC once the GitHub Actions build is
> green. Context: the app is built (unsigned) by CI because no available Mac
> can run Xcode 26; the PC's job is signing + installing onto the iPhone via
> AltStore, using Nicolas's free Apple ID.

## What already exists

- Repo: https://github.com/nictammen/timeblock-app
- CI: `.github/workflows/build-ios.yml` builds an **unsigned** `TimeBlock.ipa`
  on every push to `main`. The newest build is always at:
  **https://github.com/nictammen/timeblock-app/releases/latest**
  (direct file: `.../releases/latest/download/TimeBlock.ipa` — works in
  Safari on the iPhone, no login needed).
- The iPhone runs iOS 26. The app's deployment target is iOS 26.0.
- The app uses no special entitlements (no push, no app groups), so free
  Apple ID signing via AltStore works.

## One-time PC setup

1. Install **iTunes** and **iCloud** for Windows — must be the versions from
   Apple's website, NOT the Microsoft Store versions (AltServer requirement).
2. Download and install **AltServer** from https://altstore.io.
3. Plug the iPhone in via USB, trust the computer on the phone.
4. AltServer tray icon → Install AltStore → select the iPhone → sign in with
   the Apple ID. (An app-specific password from appleid.apple.com works if
   2FA gets in the way.)
5. On the iPhone: Settings → General → VPN & Device Management → trust the
   developer certificate. Also enable Developer Mode
   (Settings → Privacy & Security → Developer Mode, requires reboot).

## Installing / updating TimeBlock

1. Easiest: on the iPhone, open Safari and download
   https://github.com/nictammen/timeblock-app/releases/latest/download/TimeBlock.ipa
   then open it from Files and share it to AltStore.
   Alternative: download the same URL on the PC, then AltServer tray icon →
   Sideload .ipa → pick the file (phone on USB).
2. AltStore signs it with the free certificate and installs.

## Ongoing care

- **Free Apple ID signing expires every 7 days.** AltStore auto-refreshes
  installed apps whenever the phone is on the same Wi-Fi as a running
  AltServer — so leave AltServer running on the PC and it's hands-off.
- Free accounts are limited to 3 sideloaded apps and 10 App IDs per week.
- New app versions = new CI build = repeat "Installing / updating" above.
  SwiftData storage is preserved across reinstalls of the same bundle ID.

## If something breaks

- Alarm doesn't fire / no permission prompt: check Settings → TimeBlock allows
  alarms; the app requests AlarmKit authorization when saving a block with an
  alarm.
- Build issues are fixed on the Mac side (Claude Code session in
  `~/Projects/timeblock-app` on the MacBook) — the PC never compiles anything.
