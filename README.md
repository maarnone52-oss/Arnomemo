# ARNOMEMO

Reminders performed by your own characters.

ARNOMEMO is a native SwiftUI + SpriteKit reminder app for iPhone, iPad and
Mac. You build characters from your own photos (manual mapping, inspired by
Face Raiders), and each reminder is announced by a local notification and
performed by a character in a deterministic animation template. English and
Italian. It works **100% offline**: no accounts, no cloud, no AI, no
analytics.

> Status: **M01 — Design System & App Shell complete** (M01-P04). The app
> opens on its shell — Reminders, Characters, Animations, Settings — with
> honest empty states, in English and Italian. Platform-independent modules,
> contracts and tests are in `Packages/ArnomemoKit`. Next: **M02 — Local
> Photo Import & Library**. MVP target: **M08**. See
> [Documentation/ROADMAP.md](Documentation/ROADMAP.md).

## Requirements

* A Mac with **Xcode 16 or later** (macOS 14.5+). The project uses Xcode 16
  file-system synchronized groups and Swift Testing.
* Runs on iOS/iPadOS 17+ and macOS 14+ (provisional minimums).
* Nothing is signed or sent to Apple for now: CI builds are unsigned.

## Open and run

1. Open `ARNOMEMO.xcodeproj` in Xcode.
2. Select the **ARNOMEMO** target → *Signing & Capabilities* → choose your
   Team (and change the bundle ID if needed).
3. Pick a destination (an iPhone simulator, your iPhone, or *My Mac*) and
   press **Run** (⌘R).
4. Press **⌘U** to run the smoke tests.

Command line:

```sh
xcodebuild test -project ARNOMEMO.xcodeproj -scheme ARNOMEMO -destination 'platform=macOS'
swift test --package-path Packages/ArnomemoKit   # module tests (also run on Linux in CI)
python3 Scripts/verify_foundation.py             # structure, boundaries, offline policy; no Xcode needed
```

CI (GitHub Actions, development only) runs all of the above on every push
to `milestone/**` branches: Linux package tests, macOS package + app tests,
an unsigned iOS device build and iOS Simulator tests.
```

## Documentation

* [Architecture & permanent constraints](Documentation/ARCHITECTURE.md)
* [Roadmap — 12 milestones, 48 prompts](Documentation/ROADMAP.md)
* [Development log](Documentation/DevelopmentLog.md)
* [Plans](Documentation/Plans/) — one implementation plan per prompt
* [Screenshots](Documentation/Screenshots/) — captured by CI on the iOS Simulator
* [Previews](Documentation/Previews/) — HTML previews approved by the owner
  (dev tools only: they load web fonts and are never part of the app)
* [CLAUDE.md](CLAUDE.md) / [AGENTS.md](AGENTS.md) — rules for AI coding agents

## License

© 2026 Maurizio Arnone. All rights reserved.
