# Playwayk — Requirements

**Version:** 1.0 (MVP)
**Platform:** Flutter (Android + iOS)
**Status:** Pre-development

---

## 1. Product Overview

Playwayk is an alarm clock that refuses to be silenced by a half-asleep thumb. To dismiss an alarm, the user must complete a mini-game at a difficulty they chose the night before. The friction is the feature: by the time the game is beaten, the user is actually awake.

**Core loop:** Set alarm → pick game + difficulty → alarm fires → play game → hit target score → alarm stops.

**Primary user:** Chronic snoozers, students, people who dismiss alarms in their sleep and don't remember doing it.

**MVP game:** One slicing game (see §6.5 note on naming).

---

## 2. Scope

### In scope (v1)
- Alarm CRUD with repeat schedules, labels, custom sounds, snooze rules
- Reliable alarm firing on Android and iOS (see §4 — this is the hardest part of the build)
- Game-gated dismissal with 3 difficulty tiers
- Game selection library (1 game live, others shown as "Coming soon")
- Google + Apple sign-in
- Medium-long onboarding with permission priming
- Wake-up history and streak stats
- Adapty paywall + entitlement gating
- Full UI for all of the above, including the game *selection* segment

### Out of scope (v1)
- Actual game implementations (built after UI ships; ship with a playable stub)
- Sleep tracking, bedtime reminders, smart wake windows
- Social features, leaderboards, friend challenges
- Widgets, Wear OS / watchOS companions
- Multiple simultaneous game requirements per alarm

---

## 3. Tech Stack

| Layer | Choice |
|---|---|
| Framework | Flutter (stable channel) |
| State | Riverpod (codegen: `riverpod_annotation` + `riverpod_generator`) |
| Routing | `go_router`, single `router.dart` with typed routes |
| Backend | Firebase (Auth, Firestore, Analytics, Crashlytics, Remote Config) |
| Auth | Sign in with Google, Sign in with Apple |
| Monetization | Adapty (paywall + entitlements + revenue tracking) |
| Local storage | Isar or Hive — **alarms must live locally**, Firestore is sync only |
| Alarms | `alarm` package (or `android_alarm_manager_plus` + `flutter_local_notifications`) |
| Audio | `just_audio` / `audioplayers` for alarm playback loop |

**Non-negotiable:** the alarm scheduler reads from local storage, never from the network. A user with no signal at 6 AM still gets woken up.

---

## 4. Platform Constraints (read this before writing any code)

This section exists because alarm apps fail for platform reasons, not product reasons.

### Android
- Requires `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` (Android 12+). Alarm clock apps qualify for `USE_EXACT_ALARM` without a runtime prompt — declare it and justify it in Play Console.
- Requires `USE_FULL_SCREEN_INTENT` to launch the ringing screen over the lock screen. Android 14+ restricts this to alarm/calling apps — Playwayk qualifies, but the Play Console declaration must be correct or the permission is revoked on update.
- Requires `POST_NOTIFICATIONS` (13+), `RECEIVE_BOOT_COMPLETED` (reschedule after reboot), `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_MEDIA_PLAYBACK`.
- Must prompt the user to disable battery optimization for the app. OEM skins (Xiaomi, Oppo, Vivo, Samsung) kill background apps aggressively — include an OEM-specific "make sure alarms work" help screen with per-manufacturer instructions. Detect manufacturer and show the relevant one.
- Ringing runs as a **foreground service**, so audio survives the app being backgrounded.

### iOS — the important limitation
iOS does **not** allow an app to wake itself and run arbitrary code at a scheduled time. There is no true equivalent to Android's exact alarm.

What is actually possible:
- Schedule a local notification with a custom sound (max 30s per sound file; chain multiple notifications ~30s apart to simulate a continuous ring, typically 5–10 min of coverage).
- Notification opens the app → app immediately routes to the ringing screen → game gate applies.
- **Critical Alerts** entitlement (bypasses silent mode / Focus) requires a special request to Apple with justification. Apply early; approval is not guaranteed.

**Product implication:** on iOS, a user can dismiss the notification from the lock screen without opening the app. The game gate cannot be forced. Design around this:
- Chain notifications so ignoring one produces another 30s later
- On next app open after an ignored alarm, show a "you skipped the game" state that breaks the streak
- Be honest in App Store copy about iOS behavior — this prevents 1-star reviews

Do not promise identical behavior across platforms in marketing.

### Safety requirement
Every ringing screen must have an **emergency exit** — a deliberately awkward but reachable escape (e.g. hold a button for 10 seconds, with a confirmation). Someone will one day need to answer a real emergency while the alarm is screaming. Log emergency exits; count them against the streak but never block them.

---

## 5. Screen Map

```
Splash
└── Onboarding (first launch only)
    ├── 1. Welcome / value prop
    ├── 2. The problem (snooze abuse)
    ├── 3. How it works (alarm → game → awake)
    ├── 4. Pick your game (preview of library)
    ├── 5. Pick your difficulty (easy / medium / hard)
    ├── 6. Wake-up goal (what time do you want to wake up?)
    ├── 7. Permission priming (notifications, exact alarm, battery)
    ├── 8. Auth (Google / Apple / skip)
    └── 9. Paywall (Adapty) → Home

Home (Alarm List)
├── Alarm Editor (full screen or large bottom sheet)
│   ├── Time picker
│   ├── Repeat days
│   ├── Label
│   ├── Sound picker
│   ├── Snooze config
│   └── Game + Difficulty selector → Game Library
├── Game Library
│   └── Game Detail (how to play, difficulty breakdown, preview)
├── Stats / History
├── Settings
│   ├── Account
│   ├── Alarm reliability check (OEM help)
│   ├── Default game + difficulty
│   ├── Sound & vibration
│   ├── Subscription (Adapty)
│   └── About / Legal
└── Profile

Ringing Flow (separate navigation stack, no back)
├── Ringing Screen (time, label, "Play to dismiss", Snooze, Emergency exit)
├── Game Screen (difficulty target HUD, live score, alarm keeps ringing)
├── Failure State (retry, alarm continues)
└── Success Screen (time awake, streak, "Good morning") → Home
```

---

## 6. Feature Requirements

### 6.1 Authentication
- Google Sign-In and Sign in with Apple (Apple is **mandatory** for App Store review if Google is offered)
- Anonymous / skip path allowed — user can use the app fully offline; account is for sync and streak backup only
- Anonymous → signed-in account linking must preserve local alarms and stats
- Account deletion flow required by both stores (delete Firestore docs + Firebase Auth user)

### 6.2 Onboarding
Medium-long, ~9 screens. Rules:
- Ask for **zero** permissions before screen 7. Prime with an explanation screen first, then trigger the native prompt.
- Screens 4–6 collect real preferences that seed the first alarm — onboarding should end with an alarm already created, not an empty home screen.
- Paywall appears once at the end; dismissible. Adapty A/B tests paywall placement later.
- Persist a `hasCompletedOnboarding` flag locally; never re-show.

### 6.3 Alarm Management
- Create, edit, duplicate, delete, enable/disable
- Time picker (respect device 12/24h format)
- Repeat: one-off, daily, weekdays, weekends, custom day selection
- Label (optional, shown on ringing screen)
- Sound: bundled pack + device ringtone picker; volume ramp option (fade in over 30s)
- Vibration toggle + pattern
- Snooze: on/off, duration (5/10/15 min), max snooze count (0–5). **Snoozing still requires beating the game** on hard mode — that's the point.
- Per-alarm game + difficulty override (falls back to global default)
- Next-alarm summary on home ("Rings in 7h 32m")
- Free tier: max 2 active alarms

### 6.4 Ringing & Dismissal
- Full-screen over lock screen (Android), notification-launched (iOS)
- Screen shows: current time, alarm label, difficulty badge, target score, `Play to Dismiss` CTA, Snooze (if enabled + remaining), Emergency exit
- Audio loops with escalating volume; vibration per settings
- Game launches → alarm audio **continues** underneath, ducked ~40%
- On target score reached: audio stops immediately, success screen
- On failure: audio returns to full, retry screen, no penalty beyond having to play again
- Hardware back button, app-switcher swipe, and screen-off must not dismiss the alarm
- If the app is force-killed mid-ring on Android, the foreground service restarts it

### 6.5 Games & Game Selection

**Naming note:** "Fruit Ninja" is a registered trademark of Halfbrick Studios. Ship your slicing game under an original name (Fruit Slash, Slice Rush, Chop Chop, etc.) with original art. Same mechanic, different identity — that's fine; the name and visual identity are not.

**Game Library screen:**
- Grid or list of game cards: thumbnail, name, one-line mechanic, difficulty availability, lock state
- v1 has one playable game; show 4–6 "Coming soon" placeholders (Memory Match, Math Sprint, Shake It, Type It, Barcode Scan, Puzzle Slide) — this communicates roadmap and makes the library feel intentional rather than empty
- Selecting a game opens Game Detail: animated preview, how-to-play, difficulty table, "Use this game" CTA
- Free tier: 1 game unlocked, easy + medium only

**Game contract (build this abstraction now, even with one game):**

```dart
abstract class MiniGame {
  String get id;
  String get displayName;
  GameConfig configFor(Difficulty difficulty);
  Widget build(BuildContext context, GameConfig config, GameCallbacks callbacks);
}

class GameConfig {
  final int targetScore;
  final int lives;
  final Duration? timeLimit;
  final Map<String, dynamic> params; // game-specific tuning
}

class GameCallbacks {
  final void Function(int score) onScoreChanged;
  final VoidCallback onSuccess;
  final VoidCallback onFailure;
}
```

Every future game plugs in via a registry keyed by `id`. The ringing flow never knows which game it's running.

### 6.6 Difficulty System

| | Easy | Medium | Hard |
|---|---|---|---|
| Target score | 15 | 35 | 60 |
| Lives | 3 | 2 | 1 |
| Spawn rate | Slow | Medium | Fast |
| Hazards (bombs) | Off | On | On, frequent |
| Combo required | No | No | Yes (3+ chains) |
| Est. time to clear | ~30s | ~75s | ~2.5min |
| Tier | Free | Free | Premium |

Difficulty is stored per alarm and shown as a badge on the alarm card and ringing screen. Tuning values live in Remote Config so they can be adjusted post-launch without a release.

### 6.7 Stats & History
- Wake-up streak (consecutive days dismissed by playing, no emergency exit)
- Average time from ring to dismissal
- Snooze count over last 30 days
- Per-game high scores
- Simple weekly bar chart of wake times
- Free tier: last 7 days; premium: full history

### 6.8 Settings
Account, default game + difficulty, sound & vibration defaults, 24h format, alarm reliability check (OEM battery-optimization walkthrough + test-alarm button that fires in 10s), subscription management, restore purchases, privacy policy, terms, delete account.

### 6.9 Monetization (Adapty)
- Entitlement: `premium`
- Products: monthly, annual (with trial), lifetime
- Paywall placements: post-onboarding, unlocking hard mode, adding a 3rd alarm, opening a locked game, viewing full history
- Adapty paywall builder for remote-configurable paywalls — don't hardcode the paywall UI
- Gate reads from a single `premiumProvider`; never scatter entitlement checks
- Restore purchases in Settings (App Store requirement)

**Free vs Premium**

| Feature | Free | Premium |
|---|---|---|
| Active alarms | 2 | Unlimited |
| Games | 1 | All |
| Difficulty | Easy, Medium | + Hard |
| History | 7 days | Unlimited |
| Custom sounds | Bundled only | Device ringtones + custom |
| Themes | Default | All |

---

## 7. Data Model

### Local (Isar/Hive) — source of truth for scheduling

```
Alarm {
  id: String (uuid)
  hour: int
  minute: int
  label: String?
  isEnabled: bool
  repeatDays: List<int>   // 1=Mon .. 7=Sun, empty = one-off
  soundId: String
  volumeRamp: bool
  vibrate: bool
  snoozeEnabled: bool
  snoozeMinutes: int
  maxSnoozes: int
  snoozesUsed: int
  gameId: String
  difficulty: Difficulty
  createdAt: DateTime
  updatedAt: DateTime
  syncedAt: DateTime?
}
```

### Firestore — sync, backup, cross-device

```
users/{uid}
  displayName, email, photoUrl, createdAt
  settings: { defaultGameId, defaultDifficulty, is24Hour, ... }
  stats: { currentStreak, longestStreak, totalWakeUps }

users/{uid}/alarms/{alarmId}
  ...mirror of local Alarm

users/{uid}/sessions/{sessionId}
  alarmId, firedAt, dismissedAt, gameId, difficulty,
  finalScore, attempts, snoozeCount, dismissMethod: played|emergency|ignored
```

**Sync rules:** local writes first, Firestore second, last-write-wins on `updatedAt`. Never block the UI on a Firestore write. Never let the scheduler depend on a Firestore read.

**Entitlement source of truth is Adapty**, not Firestore. Do not write `isPremium` to Firestore and trust it.

---

## 8. Riverpod Structure

```
providers/
  auth_provider.dart          // authStateProvider, currentUserProvider
  alarms_provider.dart        // alarmsProvider (StreamNotifier over local db)
                              // nextAlarmProvider (derived)
  alarm_editor_provider.dart  // draft state for create/edit
  games_provider.dart         // gameRegistryProvider, selectedGameProvider
  ringing_provider.dart       // ringingSessionProvider (active alarm, score, attempts)
  premium_provider.dart       // Adapty entitlement stream
  settings_provider.dart
  stats_provider.dart
```

Use `@riverpod` codegen throughout. Keep `ringingSessionProvider` outside the widget tree lifecycle — it must survive navigation within the ringing flow.

---

## 9. Routing (`router.dart`)

Single `GoRouter` instance. Routes:

```
/splash
/onboarding/:step
/auth
/home
/alarm/new
/alarm/:id/edit
/games
/games/:gameId
/stats
/settings
/settings/reliability
/profile
/paywall
/ring/:alarmId          ← redirect guard: no back, no deep-link escape
/ring/:alarmId/play
/ring/:alarmId/success
```

Redirect logic: unauthenticated + onboarding incomplete → `/onboarding/0`. **Active ringing session overrides everything** — if an alarm is firing, any route resolves to `/ring/:alarmId`.

---

## 10. Permissions Matrix

| Permission | Platform | When to request |
|---|---|---|
| POST_NOTIFICATIONS | Android 13+ | Onboarding step 7 |
| SCHEDULE_EXACT_ALARM / USE_EXACT_ALARM | Android 12+ | Onboarding step 7 |
| USE_FULL_SCREEN_INTENT | Android 14+ | Onboarding step 7 |
| Ignore battery optimization | Android | Onboarding step 7, re-prompt from Settings |
| RECEIVE_BOOT_COMPLETED | Android | Manifest only |
| Notifications | iOS | Onboarding step 7 |
| Critical Alerts | iOS | Requires Apple entitlement — apply before launch |

---

## 11. Edge Cases

- Device reboot → reschedule all enabled alarms from local db on `BOOT_COMPLETED`
- Timezone change / DST → recompute next fire times; alarms are wall-clock, not absolute
- Two alarms same minute → fire the first, queue the second, chain the ringing flow
- Alarm fires while app is in foreground → route to ringing flow immediately
- Alarm fires during a phone call → lower volume, keep ringing, resume on call end
- User uninstalls mid-subscription → Adapty handles; restore on reinstall
- Game crashes mid-ring → catch, keep alarm ringing, show retry
- Battery dies → nothing to do, but show a "your alarm didn't fire because your device was off" note on next launch
- Clock changed manually → reschedule
- Silent/Do Not Disturb mode → Android: use alarm audio stream (bypasses DND). iOS: requires Critical Alerts.

---

## 12. Analytics Events

`onboarding_step_viewed`, `onboarding_completed`, `alarm_created`, `alarm_edited`, `alarm_deleted`, `alarm_fired`, `game_started`, `game_completed`, `game_failed`, `alarm_snoozed`, `alarm_emergency_exit`, `alarm_ignored`, `game_selected`, `difficulty_changed`, `paywall_viewed`, `paywall_dismissed`, `purchase_completed`, `reliability_check_run`.

Key metric: **dismiss-by-play rate** — % of fired alarms dismissed via game completion. That number is the product.

---

## 13. Folder Structure

```
lib/
  main.dart
  router.dart
  core/
    theme/          // colors, typography, spacing, theme_data
    constants/
    extensions/
    utils/
  data/
    models/
    local/          // isar/hive schemas + dao
    remote/         // firestore repos
    repositories/
  features/
    auth/
    onboarding/
    alarm/
      screens/
      widgets/
    games/
      registry/
      slice_game/   // the v1 game
      screens/
      widgets/
    ringing/
    stats/
    settings/
    paywall/
  providers/
  services/
    alarm_scheduler.dart
    notification_service.dart
    audio_service.dart
    adapty_service.dart
  shared/
    widgets/
```

---

## 14. Milestones

1. **Foundation** — project setup, theme, router, Firebase init, Riverpod scaffolding
2. **UI shell** — all screens built with mock data (this is what the design prompt covers)
3. **Alarm core** — local db, scheduler, notifications, ringing screen, foreground service. *Budget the most time here.*
4. **Game layer** — game contract, registry, slice game, difficulty tuning, ringing integration
5. **Auth + sync** — Google/Apple sign-in, Firestore mirror, account linking
6. **Monetization** — Adapty SDK, paywalls, entitlement gating
7. **Polish** — reliability walkthrough, OEM handling, animations, empty/error states
8. **Beta** — TestFlight + Play internal testing, focus testing on *did the alarm actually fire*

---

## 15. Open Questions

- Should snoozing require the game, or is a free snooze the humane default? (Recommendation: configurable, game-gated by default on hard.)
- Should the streak break on emergency exit, or only on ignored alarms?
- iOS Critical Alerts — apply now or launch without and add later?
- Does the alarm keep ringing during the game, or drop to a tense background loop? (Recommendation: keep it, ducked — silence removes the urgency.)
- Offline-only mode as a selling point for privacy-conscious users?