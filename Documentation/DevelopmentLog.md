# ARNOMEMO Development Log

Newest entries first. One entry per prompt. Never record a result that was
not actually observed.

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
