# ARNOMEMO Development Log

Newest entries first. One entry per prompt. Never record a result that was
not actually observed.

---

## 2026-12-11 — M00-P02 Module Boundaries & Contracts

**Branch:** `milestone/00-project-foundation` (continued from 33d0154)
**Status:** ✅ PASS (updated 2026-12-13) — all code, tests and docs done and
verified. Initially PARTIAL because the approved milestone list was not
available; on 2026-12-13 the owner approved the existing M00–M11 titles, and
ROADMAP.md was updated accordingly (pending-alignment note removed).

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-11-M00-P02-module-boundaries.md`
  (writing-plans; executed natively in this session).
* TDD: tests + API skeleton pushed to temporary branch `tdd/m00-p02-red`;
  RED observed on Linux CI run 48839611418 (compiled, assertions failed for
  missing behaviour); GREEN on run 48840211381.
* Review: independent reviewer subagent → "ready with fixes". Fixed with
  new RED→GREEN cycles: re-activating a reminder left an orphan alarm (RED in
  run 48841560629), `FrameClock` trapped on infinite/huge input (crash seen in
  run 48841300685), import check missed `public`/`@preconcurrency`/`import
  struct` forms (reproduced locally), descriptors not cross-checked with
  Package.swift, schedule JSON used unstable `_0` keys (labelled now).
  Deferred to backlog: DST-gap tests, clamping advance for M04, playback
  frame-driving entry point, launch-time reconciliation.

### Done
* Local package `Packages/ArnomemoKit` (Swift 6 mode, typed throws,
  Foundation only): Domain, Persistence, Scheduling (+ `ReminderLifecycle`),
  Templates, Characters, Animation (+ `PlaybackStateMachine`, `FrameClock`),
  TestSupport (doubles + `ReminderRepositoryContract`,
  `ReminderSchedulerContract`). Linked into the app via one product.
* App: `App/ArchitectureManifest.swift` + `ArchitectureTests` (module graph on
  iOS/macOS); development screen now shows step M00-P02 (UI otherwise
  unchanged).
* `Scripts/verify_foundation.py`: import rules per module, no external
  packages, Package.swift ↔ descriptors ↔ allowed map, doubles not in app.
* CI: `swift test` on Linux (`swift:6.1-noble`) and on macOS.
* Docs: ARCHITECTURE (modules, directions, data ownership, errors, DI,
  extension points), AGENTS, ROADMAP (M00-P02 row, pending-alignment note).
* Nothing real implemented for alarms, persistence, rendering or photo editing.

### Main-branch recommendation (no change made)
* State: the remote has a single branch, `milestone/00-project-foundation`,
  which GitHub made the default because the repository was empty. No `main`.
  Branch protection/rulesets are unavailable (private repo on the free plan:
  API returns 403 "Upgrade to GitHub Pro").
* Recommended baseline: create `main` at **33d0154** (end of M00-P01, CI
  green, before M00-P02), set it as the default branch, then open a pull
  request `milestone/00-project-foundation → main` to review M00-P02. Merge
  only with the owner's approval. Without protection, rely on the agent rule
  "never push to main / never force-push".

### Verification (observed)
* Local (Linux, no Swift): `python3 Scripts/verify_foundation.py` → all
  checks PASS; boundary checks proven to fail on injected `import SwiftUI`,
  `public import SwiftUI`, `@preconcurrency import SpriteKit`,
  `import struct SwiftData.Query` and a mismatched descriptor.
* GitHub Actions run 48841892692 (same code as the pushed branch head):
  * Linux `swift:6.1-noble` (Swift 6.1.3): ArnomemoKit **43/43 tests passed**.
  * macOS 15, Xcode 16.4: ArnomemoKit 43/43 passed; app `xcodebuild test`
    **13/13 passed** (8 foundation + 5 architecture), TEST SUCCEEDED.
  * iOS device generic build: BUILD SUCCEEDED.
  * iOS Simulator (iPhone 16 Pro): app tests **13/13 passed**.
  * Platform-independent checks job: passed.
* Not verified: signed runs on physical devices; visual review of the
  unchanged development screen.

---

## 2026-12-11 — M00-P01 Project Foundation

**Branch:** `milestone/00-project-foundation`
**Status:** ✅ PASS (builds and tests verified on GitHub Actions, Xcode 16.4)

### Environment inspected
* Repository `maarnone52-oss/Arnomemo` (private) was **empty**: no commits,
  no branches. `main` does not exist yet on the remote.
* Session ran on **Linux x86_64** (cloud): git 2.43, Python 3.13.
  **No Xcode, no Swift toolchain, no Apple SDKs** available locally.

### Done
* Native multiplatform SwiftUI project `ARNOMEMO.xcodeproj` (Xcode 16 format,
  synchronized groups), one app target for iOS/iPadOS 17+ and macOS 14+, plus
  a hosted Swift Testing target and a shared scheme.
* Modular folders: `App/ Core/ Features/ Services/ Platform/ Resources/
  Tests/ Documentation/` (+ `Config/`, `Scripts/`, `.github/`).
* Development screen: an instant-photo "print" (deterministic Canvas
  placeholder image + ARNOMEMO wordmark) on a night-blue table, with subtitle,
  version, milestone, step and platform. Dynamic Type text styles, VoiceOver
  grouping, header trait, Reduce Motion respected (single settle animation).
* Core models: `AppInfo`, `Roadmap` (12 milestones × 4 prompts, MVP = M08),
  `OfflinePolicy`; `PlatformInfo` abstraction; `Services` namespace.
* macOS App Sandbox entitlements **without** network keys.
* Smoke tests (8 Swift Testing tests): identity, version fallback/parsing,
  roadmap shape (12/48), MVP = M08, current = M00-P01, offline policy,
  screen construction.
* `Scripts/verify_foundation.py`: platform-independent structure,
  project-file, roadmap and offline-policy checks.
* GitHub Actions CI (dev tool only): Linux checks + macOS 15 runner building
  and testing on macOS, building for iOS device, testing on iOS Simulator.
* Docs: README, CLAUDE.md, AGENTS.md, .gitignore, ARCHITECTURE, ROADMAP,
  this log.

### Decisions
* Single multiplatform target (not Catalyst), iOS 17 / macOS 14 minimums.
* Swift Testing (Xcode 16+), Swift 5 language mode for now.
* Bundle ID placeholder `it.arnone.arnomemo`; Team must be set in Xcode.
* Milestone titles M01–M11 are a proposal pending owner review.
* Subtitle "Animated photo memories, made on your device" is a placeholder.

### Verification (observed)
* Local (Linux): `python3 Scripts/verify_foundation.py` → 45/45 checks PASS.
* GitHub Actions run 48826184709 on commit 27af5c6, runner macos-15,
  Xcode 16.4, Swift 6.1.2:
  * macOS: `xcodebuild test` → **TEST SUCCEEDED**, 8/8 tests passed.
  * iOS device (generic, unsigned): `xcodebuild build` → **BUILD SUCCEEDED**.
  * iOS Simulator (iPhone 16 Pro): `xcodebuild test` → **TEST SUCCEEDED**,
    8/8 tests passed.
* Not verified: running on a physical iPhone/iPad/Mac with signing (needs
  the owner's Team in Xcode); visual review of the screen (no screenshot
  taken in CI).

### Notes
* Because the repository was empty, GitHub made
  `milestone/00-project-foundation` the default branch. `main` was not
  created or touched; the owner decides how to set it up.
* CI warning: `actions/checkout@v4` targets the deprecated Node 20 runtime
  (non-blocking; review in M00-P02).
* The owner's current Macs (Catalina / High Sierra) cannot run Xcode 16;
  local builds need a newer Mac (e.g. Apple-silicon Mac mini). CI covers
  builds meanwhile.
