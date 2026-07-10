# TimeBlock — v1

Time-blocking app where every block carries a real AlarmKit alarm. Snooze/Stop
responses are recorded and turned into a completion-rate mirror. Full product
brief: [HANDOFF.md](HANDOFF.md).

## ⚠️ Status: code complete, blocked on hardware

The v1 codebase is fully written (July 10, 2026) but **cannot be built on this
Mac**. It's a 2015 MacBook Pro (MacBookPro12,1, dual-core i5, 8 GB RAM) on
macOS 12.7.6 Monterey — the last macOS this hardware officially supports.

The chain of requirements: AlarmKit → iOS 26 SDK → Xcode 26 → macOS 15.4+
(Sequoia) → a Mac this machine can never become. The newest Xcode Monterey can
run is 14.2 (iOS 16 SDK), which has neither AlarmKit nor SwiftData, so Xcode
was deliberately not installed here.

### Options, roughly in order of sanity

1. **A newer Mac** (recommended). Any Apple-silicon Mac on macOS 15.4+ works —
   a used M1/M2 Mac mini is the cheapest path. Clone/copy this folder, open
   `TimeBlock.xcodeproj`, done.
2. **Cloud Mac** (MacStadium, AWS EC2 Mac). Builds fine, but free-Apple-ID
   signing needs the iPhone plugged into the build Mac over USB, which defeats
   the daily-driver workflow. Only sensible with a paid developer account +
   TestFlight.
3. **OpenCore Legacy Patcher** to force Sequoia onto this 2015 MBP.
   Unsupported hack; Xcode 26 on a dual-core i5 with 8 GB will be extremely
   slow (48 GB free disk is also tight). Technically possible, not pleasant.
4. **Descope to iOS 16 notifications** instead of AlarmKit. Not recommended —
   undismissable alarms *are* the product wedge; notifications are exactly the
   passive thing this app exists to replace.

## Building (on a capable Mac)

1. Xcode 26+ (Mac App Store), open once, accept license, install iOS support.
2. Open `TimeBlock.xcodeproj` → target **TimeBlock** → Signing & Capabilities
   → check "Automatically manage signing" → Team = personal Apple ID.
3. iPhone: enable Developer Mode (Settings → Privacy & Security → Developer
   Mode), plug in, select as run target, Run.
4. First install: Settings → General → VPN & Device Management → trust cert.
5. Free signing expires after 7 days — rebuild weekly with the phone plugged in.

## Layout

```
TimeBlock/
  TimeBlockApp.swift        app entry, dark mode, shared ModelContainer
  Persistence.swift         one ModelContainer shared by UI and alarm intents
  Models/
    Block.swift             Block model + recurrence/occurrence math
    AlarmResponse.swift     the behavioral record (snoozed/stopped + when)
  Alarms/
    AlarmService.swift      AlarmKit wrapper: auth, schedule, cancel
    AlarmIntents.swift      Snooze/Stop LiveActivityIntents → record + act
  Views/
    RootView.swift          two tabs: Schedule, Stats
    ScheduleView.swift      today + 6 days + "Later", tap to edit, swipe to delete
    BlockEditorView.swift   create/edit form
    StatsView.swift         completion mirror per block title
TimeBlock-Info.plist        NSAlarmKitUsageDescription (merged into generated plist)
```

## Design decisions worth knowing

- **One alarm per block, keyed by the block's UUID.** Recurring blocks use
  AlarmKit's repeating relative schedules, so the system re-arms them; no
  background rescheduling logic needed.
- **Responses are recorded inside the alarm-button App Intents**
  (`StopAlarmIntent` / `SnoozeAlarmIntent` run in the app process). "Completed"
  in stats = a day with at least one Stop press for that title; Stop doesn't
  distinguish "did it" from "consciously skipped" in v1 — that nuance is v2
  territory.
- **Stats group by block title**, so renaming a block starts a new series
  (responses are denormalized with the title for exactly this reason).
- **No widget extension yet.** The snooze countdown works without one; a Live
  Activity rendering `AlarmAttributes<BlockAlarmMetadata>` would make the
  lock-screen countdown pretty and is a natural v1.5, along with an app icon
  (no asset catalog yet).

## Caveat: written blind

This code was written on a machine that cannot compile it, from AlarmKit's
WWDC25 API surface. Expect the first build to surface small API drift —
almost certainly confined to `Alarms/AlarmService.swift` and
`Alarms/AlarmIntents.swift` (exact initializer signatures for
`AlarmPresentation.Countdown`, `AlarmManager.AlarmConfiguration`, etc.).
Fastest fix: run Claude Code on the build Mac and say "fix the build errors."
