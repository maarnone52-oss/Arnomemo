# ARNOMEMO

Animated photo memories, made on your device.

ARNOMEMO is a native SwiftUI + SpriteKit app for iPhone, iPad and Mac. You
pick a photo, manually map part of it onto a character, and play it through
deterministic animation templates. It works **100% offline**: no accounts,
no cloud, no AI, no analytics.

> Status: **M00-P01 — Project Foundation** (development screen only).
> MVP target: **M08**. See [Documentation/ROADMAP.md](Documentation/ROADMAP.md).

## Requirements

* A Mac with **Xcode 16 or later** (macOS 14.5+). The project uses Xcode 16
  file-system synchronized groups and Swift Testing.
* Runs on iOS/iPadOS 17+ and macOS 14+.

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
python3 Scripts/verify_foundation.py   # structure + offline-policy checks, no Xcode needed
```

## Documentation

* [Architecture & permanent constraints](Documentation/ARCHITECTURE.md)
* [Roadmap — 12 milestones, 48 prompts](Documentation/ROADMAP.md)
* [Development log](Documentation/DevelopmentLog.md)
* [CLAUDE.md](CLAUDE.md) / [AGENTS.md](AGENTS.md) — rules for AI coding agents

## License

© 2026 Maurizio Arnone. All rights reserved.
