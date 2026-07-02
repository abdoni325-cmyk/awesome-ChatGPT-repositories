# CarLyrics

An iOS app that shows **real-time, time-synced lyrics for whatever is playing in Apple Music** — on your phone, on **CarPlay**, in a **Live Activity** (Lock Screen / Dynamic Island), and in a **home-screen widget**.

```
CarLyrics/
├── project.yml                     ← XcodeGen spec (generates CarLyrics.xcodeproj)
├── CarLyrics/                      ← main app target
│   ├── CarLyricsApp.swift          ← SwiftUI entry point + shared AppModel
│   ├── Info.plist                  ← CarPlay scene manifest, usage descriptions
│   ├── CarLyrics.entitlements      ← CarPlay audio + App Group
│   ├── CarPlay/
│   │   └── CarPlaySceneDelegate.swift  ← CPListTemplate lyric display
│   ├── Models/
│   │   └── SyncedLyrics.swift      ← LyricLine model + LRC parser
│   ├── Services/
│   │   ├── NowPlayingMonitor.swift ← observes the Apple Music system player
│   │   ├── LRCLIBService.swift     ← fetches synced lyrics from LRCLIB
│   │   ├── LyricsSyncEngine.swift  ← maps playback time → current line
│   │   └── LiveActivityManager.swift
│   └── Views/                      ← phone UI (auto-scrolling lyrics)
├── CarLyricsWidgets/               ← widget extension target
│   ├── LyricsLiveActivity.swift    ← the real-time surface (ActivityKit)
│   └── NowPlayingLyricWidget.swift ← home-screen snapshot widget
└── Shared/                         ← types compiled into both targets
```

## How it works

1. **`NowPlayingMonitor`** observes `MPMusicPlayerController.systemMusicPlayer`
   (the Apple Music app itself), so CarLyrics doesn't need to play audio —
   it mirrors whatever Music is playing and polls the playback position.
2. **`LRCLIBService`** fetches time-synced LRC lyrics from
   [LRCLIB](https://lrclib.net) (free, open lyrics database), matched by
   track title, artist, album, and duration.
3. **`LyricsSyncEngine`** maps the live playback position onto the current
   lyric line and publishes it to every surface:
   - the phone UI (auto-scrolling highlighted lyrics),
   - the **CarPlay** scene (a `CPListTemplate` window of lines around the
     current one, rebuilt as playback advances),
   - the **Live Activity** (current + next line on the Lock Screen and in
     the Dynamic Island),
   - a shared App Group snapshot the **home-screen widget** reads.

## Building

Requirements: Xcode 15+, iOS 17+ device, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
cd CarLyrics
xcodegen generate
open CarLyrics.xcodeproj
```

Then in Xcode:

1. In **Signing & Capabilities** for both targets, select your team and
   change the bundle IDs from `com.example.carlyrics*` to your own.
2. Replace the App Group ID `group.com.example.carlyrics` with one
   registered to your team (also update it in `Shared/SharedSnapshot.swift`
   and both `.entitlements` files).
3. Run on a **physical device** signed into Apple Music. Play a song in the
   Music app, open CarLyrics, and grant media-library access.
4. Test CarPlay via **Xcode ▸ Open Developer Tool ▸ Simulator ▸ I/O ▸
   External Displays ▸ CarPlay**, or a real head unit.

## Things Apple requires (and honest limitations)

- **CarPlay entitlement** — apps only appear on CarPlay after Apple grants a
  CarPlay entitlement. Apply at
  <https://developer.apple.com/contact/carplay/> (this app uses the *audio*
  category, `com.apple.developer.carplay-audio`). Until it's granted, the
  CarPlay scene runs in the simulator but won't appear on a real car.
- **CarPlay UI is template-based** — CarPlay apps can't draw free-form UI, so
  lyrics are rendered as a scrolling list template, not a karaoke canvas.
- **Apple Music lyrics aren't public API** — Apple doesn't expose Music's
  own lyrics to third-party apps, so lyrics come from LRCLIB. Coverage is
  very good for popular music but not universal; unmatched tracks show
  "No lyrics found".
- **Live Activity updates come from the app** — iOS suspends normal apps in
  the background, so lyric updates pause if CarLyrics is fully backgrounded
  for a long time. On CarPlay this isn't an issue (the scene keeps the app
  alive); for the Lock Screen, keeping updates flowing indefinitely would
  require ActivityKit push updates from a server.
- **Home-screen widgets aren't real-time by design** — iOS refreshes them on
  a budget, so the widget shows the latest snapshot; the Live Activity is
  the real-time surface.
