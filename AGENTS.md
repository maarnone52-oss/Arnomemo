# AGENTS.md — rules for any coding agent working on ARNOMEMO

These rules apply to every agent (Claude, Codex, others). `CLAUDE.md` adds
Claude-specific notes and defers to this file.

## Permanent product constraints

* **100% offline.** No runtime networking: no `URLSession`, `URLRequest`,
  `Network` framework, sockets, remote web content, push, CloudKit/iCloud.
* **Native only.** Swift, SwiftUI, SpriteKit, Core Graphics, AVFoundation,
  PhotosUI — supported public Apple APIs. No third-party runtime packages
  without explicit owner approval.
* **No AI / ML.** No Core ML, Vision, generative or external APIs. Photographic
  texture mapping is **manual** (user positions/scales/masks), inspired by
  Face Raiders.
* **Deterministic animation templates.** Same input ⇒ same frames. Any
  randomness must be seeded and recorded.
* **No backend, cloud, analytics or telemetry.**
* GitHub and Notion are development tools only.

## Workflow

* Work is split into milestones `M00…M11`, 4 prompts each (`Mxx-Pyy`).
  Complete **only** the prompt requested, then stop.
* One branch per milestone: `milestone/NN-short-name`. Never commit directly
  to `main`. **Never force-push. Never merge into `main`** — the owner merges.
* Before committing: run `python3 Scripts/verify_foundation.py`; when Xcode is
  available also run `xcodebuild test` for macOS and an iOS Simulator.
* **Never fabricate results.** If a build or test could not be run, say so and
  mark the prompt **PARTIAL** or **BLOCKED**.
* Append an entry to `Documentation/DevelopmentLog.md` for every prompt and
  update the status column in `Documentation/ROADMAP.md`.
* Finish with a handoff report: status (PASS/PARTIAL/BLOCKED), branch, commit
  hash, changed files, technical decisions, build/test results, blockers.

## Code conventions

* Put code in the right layer: `App/`, `Core/`, `Features/<Name>/`,
  `Services/`, `Platform/`, `Resources/`. Tests in `Tests/ARNOMEMOTests/`.
* Platform-independent code goes in `Packages/ArnomemoKit` (Domain,
  Persistence, Scheduling, Templates, Characters, Animation). Package files
  import **only** Foundation and the sibling modules allowed in
  `Documentation/ARCHITECTURE.md`; Apple UI/platform frameworks belong in the
  app (`Platform/`, `Features/`, `App/`). Run `swift test --package-path
  Packages/ArnomemoKit` (CI also runs it on Linux).
* Every real implementation of a contract must pass its contract suite in
  `ArnomemoTestSupport`. Test doubles are never linked into the app.
* Use typed throws for contract errors and inject time via `DateProvider`.
* Every error enum conforms to `CodedError` with a permanent code (see the
  table in ARCHITECTURE.md). Log codes, never error payloads.
* Never log user text (reminder titles, character names, photos). Log only
  named `LogEvent`s with non-personal public metadata.
* Files are picked up automatically (synchronized groups) — do not hand-edit
  `project.pbxproj` unless changing build settings.
* Do not put non-Swift, non-asset files (README, .gitkeep…) inside target
  folders: they would be copied into the app bundle.
* UI uses design-system tokens only (`ArnoColor`, `ArnoFont`, `ArnoSpacing`,
  `ArnoRadius` in `Features/DesignSystem/`). New text/background pairs must
  be added to the contrast test.
* Every user-visible string goes into `Resources/Localizable.xcstrings`
  with an Italian translation (English is the source language).
* Accessibility is required: Dynamic Type text styles, VoiceOver labels,
  Reduce Motion respected, sufficient contrast.
* Commands that adjust something visible live **below** the area they affect
  (owner preference), especially on iPhone.
