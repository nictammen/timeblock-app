# Time-Block Alarm App — Project Handoff

> Give this file to Claude Code on the Mac as the starting brief. It captures the full product
> design from the original brainstorm (July 2026, on Nicolas's PC).

## Who this is for

Nicolas — building this for himself first (personal daily-driver), App Store later only if it
earns it. He has built personal tools before (market scanner, Intrinsic fundamentals app);
comfortable reading code, prefers dark-mode, clean minimal UIs.

## The product in one paragraph

A time-blocking app where every block can carry a **real alarm** (iOS 26 AlarmKit — full-screen,
breaks silent mode, undismissable until acted on). The alarm has exactly two buttons: **Snooze**
("still on my plate, ask me again") and **Stop** ("I consciously chose to do it / skip it").
Every snooze/stop press is recorded, which gives the app the one stat no calendar has:
**completion rate per recurring intention** — "you've scheduled gym 9 times in 3 weeks and made
it twice." The app doesn't judge, gamify, or add streaks/confetti. It just holds up the mirror.
Later (v2): an LLM assistant with memory over this behavioral data, and Google Calendar sync.

## Why this and not another time-blocking app

Time blocking + calendar sync is crowded (Structured, Motion, Reclaim, Sunsama). The wedge is:

1. **Alarms with consequences, not passive notifications.** Snooze vs Stop forces a conscious
   decision every time. That interaction doesn't exist elsewhere.
2. **Completion-rate mirror.** Trivial to compute once alarm responses are captured; emotionally
   the core of the product. Gets MORE valuable the longer you use it (anti-churn).
3. **(v2) Assistant that knows your behavioral record**, not just your calendar — "you always
   kill the gym alarm before 7am but hit it 80% of the time at 5pm — move it?" The alarm data
   is the moat; nobody can replicate the assistant without it.

Also distinct: **deadline-aware nagging** for things you want to do but never schedule
(e.g. planning a date). Set an intention with a deadline → app alerts N days before → snooze
keeps it coming back, stop is an explicit conscious cancel. Possibly the most original feature.

## v1 scope (build ONLY this first)

- Create/edit/delete time blocks (title, date, start/end, optional recurrence, importance 1–5)
- Attach an alarm to a block (toggle, custom snooze duration: 10/15/30/60 min)
- AlarmKit alarm fires → Snooze / Stop → response recorded with timestamp
- Stats view: per recurring block title, scheduled count vs completed count, completion %
- Simple day-timeline UI (today + upcoming), dark mode
- Local storage only (SwiftData). No accounts, no sync, no calendar integration, no LLM.

Explicitly OUT of v1: Google Calendar sync, the assistant/LLM, Android, widgets, watch app.

## v2 roadmap (do not build yet)

- Pre-alert countdown Live Activity for high-importance blocks (AlarmKit supports countdown
  presentations) — "meeting at 9am, importance 5/5" shows approaching on lock screen
- Deadline-aware intentions with lead-time alerts ("alert me 3 days before")
- Importance-based advance reminders (day before / week before)
- LLM assistant page: natural language → structured scheduling calls ("gym at 8am, 15-min
  snooze, reminder tonight to set clothes out"), plus reflection prompts driven by completion
  data ("you keep scheduling this and missing it — what's going on?"). Tone: neutral mirror,
  never cheerleader.
- Google Calendar sync

## Technical decisions already made

- **Native Swift + SwiftUI**, iOS 26 minimum deployment target. No cross-platform framework —
  AlarmKit is native-only and is the whole point.
- **AlarmKit** for alarms: request authorization (`NSAlarmKitUsageDescription` in Info.plist),
  schedule alarms with custom snooze countdown, custom Stop/Repeat button labels/colors.
  Capture which button the user pressed — that's the core data feed.
- **SwiftData** for persistence. Rough model:
  - `Block`: title, start, end, recurrenceRule?, importance, alarmEnabled, snoozeDuration
  - `AlarmResponse`: blockID, firedAt, action (.snoozed | .stopped), respondedAt
  - Completion stats derived from AlarmResponse grouped by block title/series.
- **Free Apple ID signing** for now (7-day expiry, rebuild weekly with iPhone plugged in).
  Enable Developer Mode on the iPhone (Settings → Privacy & Security → Developer Mode).
  Upgrade to paid $99 account + TestFlight only when weekly re-signing gets annoying.

## Getting started on the Mac

1. Install Xcode from the Mac App Store (big download — start it first), open once to accept
   license + install iOS platform support.
2. Install Claude Code: npm install -g @anthropic-ai/claude-code (or the native installer).
3. Create the project folder, drop this file in it, cd into it, run claude, and say:
   "Read HANDOFF.md and build v1."
4. Xcode signing: project → Signing & Capabilities → check "Automatically manage signing" →
   Team = your personal Apple ID team. Plug in the iPhone, select it as the run target, Run.
   First install: on the phone, Settings → General → VPN & Device Management → trust your cert.

## Success criterion for v1

Nicolas uses it daily for a month on his real schedule (gym, laundry, date planning). If he's
still using it in week 4, build v2. If not, the completion-rate mirror wasn't enough — learn
why before writing more code.
