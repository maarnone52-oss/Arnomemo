# ARNOMEMO Architecture

## Product in one line

ARNOMEMO turns the user's own photos into short animated memories: the user
manually maps part of a photo (for example a face) onto characters that move
through deterministic animation templates — inspired by Nintendo's Face
Raiders, but with manual mapping instead of automatic detection.

## Permanent constraints (apply to every milestone)

| Rule | Meaning in practice |
|---|---|
| 100% offline | No runtime networking of any kind. No `URLSession`, `Network`, sockets, web views loading remote content. macOS entitlements contain **no** network keys. |
| Native only | Swift, SwiftUI, SpriteKit, Core Graphics, AVFoundation, PhotosUI. Supported public Apple APIs only. No third-party runtime dependencies. |
| No AI / ML | No Core ML, Vision face detection, generative models or external APIs. Texture mapping is **manual**. |
| Deterministic animation | Templates are data (keyframes, easing, paths) evaluated on a fixed timestep. Same input ⇒ same frames. No unseeded randomness. |
| No backend / cloud / analytics | No accounts, telemetry, crash uploaders, CloudKit or iCloud sync. |
| Dev tools ≠ runtime | GitHub (code, CI) and Notion (planning) are development tools only; nothing in the app talks to them. |

`Scripts/verify_foundation.py` scans Swift sources for forbidden APIs and
runs in CI on every push.

## Project layout

```
ARNOMEMO.xcodeproj      Xcode 16 project (file-system synchronized groups)
App/                    @main entry point, scenes, app-level wiring
Core/                   Pure Swift models and rules (AppInfo, Roadmap, OfflinePolicy)
Features/               One folder per feature (Development/ for now)
Services/               On-device services (storage, export…) — from M02
Platform/               iOS/macOS differences behind small abstractions
Resources/              Assets.xcassets (AppIcon, AccentColor), later templates
Tests/ARNOMEMOTests/    Swift Testing unit/smoke tests
Config/                 Entitlements (macOS sandbox, no network)
Documentation/          Architecture, roadmap, development log
Scripts/                Platform-independent verification scripts
.github/workflows/      CI (development only)
```

The project uses **file-system synchronized groups** (Xcode 16, objectVersion
77): any Swift file added inside `App/ Core/ Features/ Services/ Platform/
Resources/` is automatically part of the app target; files in `Tests/` belong
to the test target. No manual project-file edits are needed to add files.

## Targets

| Target | Type | Platforms | Minimums |
|---|---|---|---|
| ARNOMEMO | Application (single multiplatform target) | iPhone, iPad, Mac (native, not Catalyst) | iOS 17.0, macOS 14.0 |
| ARNOMEMOTests | Unit tests, hosted by the app | same | same |

Bundle ID `it.arnone.arnomemo` is a placeholder; set your own Team and bundle
ID in *Signing & Capabilities* before running on a device.

## Layering

```
App  ──▶  Features  ──▶  Services  ──▶  Core
              │              │
              └──▶ Platform ◀┘
```

* **Core** has no SwiftUI/UIKit/AppKit imports beyond Foundation; it is fully
  unit-testable.
* **Features** own their views and view state; they talk to Services through
  protocols introduced when needed (no speculative abstractions).
* **Platform** isolates `#if os(...)` so features stay clean.

## Key technical decisions (M00-P01)

1. **Single multiplatform target** (`SDKROOT = auto`, `SUPPORTED_PLATFORMS =
   iphoneos iphonesimulator macosx`) instead of separate iOS/macOS targets —
   one code base, fewer settings to keep in sync.
2. **Minimum iOS 17 / macOS 14** — modern SwiftUI (Observation, SpriteView,
   `scrollBounceBehavior`) while still covering most devices.
3. **Swift Testing** for tests (requires Xcode 16+).
4. **Swift 5 language mode** for now; strict Swift 6 concurrency is planned
   once the engine shape is clear (M04).
5. **macOS App Sandbox without network entitlements** enforces the offline
   rule at OS level on Mac.
6. Generated Info.plist (`GENERATE_INFOPLIST_FILE = YES`).
