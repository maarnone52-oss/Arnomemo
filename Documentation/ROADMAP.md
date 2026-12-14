# ARNOMEMO Roadmap

12 milestones (M00–M11) × 4 prompts = **48 prompts**. **MVP target: M08.**

Milestone titles M00–M11 were **approved by the owner on 2026-12-13**.
Revised the same day after the owner's decisions: ARNOMEMO is a **reminder
app** whose reminders are performed by the user's own characters (M07
became "Reminders & Local Notifications", M08 now integrates animated
reminders), and the app is **bilingual, English and Italian, from M01**.
Keep them in sync with `Core/Roadmap.swift` (checked by
`Scripts/verify_foundation.py`).

Every prompt must respect the permanent constraints in `ARCHITECTURE.md` (100% offline, native Swift, no AI/ML, no networking).

Status legend: ✅ done · 🟡 partial · ⬜ planned

## M00 — Project Foundation

Repository, multiplatform Xcode project, development screen, docs, smoke tests, CI.

| Prompt | Scope | Status |
|---|---|---|
| M00-P01 | Foundation: project, folders, dev screen, docs | ✅ |
| M00-P02 | Module boundaries & contracts (ArnomemoKit package, domain types, service protocols, test doubles) | ✅ |
| M00-P03 | Core utilities: logging (on-device), errors, identifiers | ✅ |
| M00-P04 | Foundation review & M01 readiness | ✅ |

## M01 — Design System & App Shell

Colors, type scale, spacing, components; navigation shell for iPhone, iPad and Mac; English + Italian string catalog from the start.

| Prompt | Scope | Status |
|---|---|---|
| M01-P01 | Design tokens (color, type, spacing) & string catalog (en, it) | ✅ |
| M01-P02 | Reusable components & accessibility baseline | ✅ |
| M01-P03 | App shell & navigation (iOS/macOS) | ✅ |
| M01-P04 | Design system review & snapshot previews | ✅ |

## M02 — Local Photo Import & Library

Import photos with PhotosPicker / file importer, store them locally, browse them.

| Prompt | Scope | Status |
|---|---|---|
| M02-P01 | Photo import (PhotosPicker, file importer) | ✅ |
| M02-P02 | Local storage model (app container) | ✅ |
| M02-P03 | Library browser UI | ✅ |
| M02-P04 | Import edge cases, memory limits, tests | ✅ |

## M03 — Manual Texture Mapping Editor

User manually positions, scales, rotates and masks a photo region (e.g. a face) — no automatic detection.

| Prompt | Scope | Status |
|---|---|---|
| M03-P01 | Editor canvas & gestures | ✅ |
| M03-P02 | Mask shapes & manual alignment guides | ✅ |
| M03-P03 | Texture extraction (Core Graphics) | ✅ |
| M03-P04 | Editor accessibility, undo, tests | ⬜ |

## M04 — SpriteKit Scene Engine

SpriteKit scenes hosted in SwiftUI (SpriteView) with a deterministic fixed-timestep clock.

| Prompt | Scope | Status |
|---|---|---|
| M04-P01 | SpriteView host & scene lifecycle | ⬜ |
| M04-P02 | Deterministic clock & seeded state | ⬜ |
| M04-P03 | Scene graph & asset loading | ⬜ |
| M04-P04 | Engine performance & tests | ⬜ |

## M05 — Deterministic Animation Templates

Data-driven templates (keyframes, easing, paths) that always produce the same result.

| Prompt | Scope | Status |
|---|---|---|
| M05-P01 | Template data model (Codable) | ⬜ |
| M05-P02 | Keyframe/easing interpreter | ⬜ |
| M05-P03 | First 3 bundled templates | ⬜ |
| M05-P04 | Determinism tests (frame hashes) | ⬜ |

## M06 — Textured Characters in Scenes

Apply user textures to sprites/characters (SKWarpGeometry, masks), Face Raiders-inspired.

| Prompt | Scope | Status |
|---|---|---|
| M06-P01 | Texture → sprite pipeline | ⬜ |
| M06-P02 | Warp geometry & deformation | ⬜ |
| M06-P03 | Character rigs per template | ⬜ |
| M06-P04 | Visual QA & tests | ⬜ |

## M07 — Reminders & Local Notifications

Reminders stored on the device and fired by local notifications (UserNotifications, no push, no server); opening a reminder plays its character animation.

| Prompt | Scope | Status |
|---|---|---|
| M07-P01 | On-device reminder storage (`ReminderRepository`) & reminder editor screens | ⬜ |
| M07-P02 | Local notifications (`ReminderScheduler`), permission flow | ⬜ |
| M07-P03 | Notification → open the app → play the reminder's animation (+ bundled sound) | ⬜ |
| M07-P04 | Launch reconciliation (orphan / missing events) & notification tests | ⬜ |

## M08 — MVP Integration: Animated Reminders — 🎯 MVP

End-to-end flow: photo → character → template → reminder → local notification → animated playback, fully offline. MVP TARGET.

| Prompt | Scope | Status |
|---|---|---|
| M08-P01 | End-to-end flow integration | ⬜ |
| M08-P02 | Playback controls & local audio (AVFoundation) | ⬜ |
| M08-P03 | Share an animation as a video, offline (AVAssetWriter) | ⬜ |
| M08-P04 | MVP verification (TestFlight only when the owner allows sending to Apple) | ⬜ |

## M09 — Template Library Expansion

More templates, template picker, per-template options.

| Prompt | Scope | Status |
|---|---|---|
| M09-P01 | Template picker UI | ⬜ |
| M09-P02 | Templates batch 2 | ⬜ |
| M09-P03 | Per-template parameters | ⬜ |
| M09-P04 | Library tests | ⬜ |

## M10 — Accessibility, Localization & Polish

VoiceOver, Dynamic Type, Reduce Motion, review of the English/Italian translations, visual polish.

| Prompt | Scope | Status |
|---|---|---|
| M10-P01 | Accessibility audit & fixes | ⬜ |
| M10-P02 | Localization review & completeness (en, it) | ⬜ |
| M10-P03 | Visual & motion polish | ⬜ |
| M10-P04 | Polish review | ⬜ |

## M11 — Release Readiness

App icons, privacy manifest, App Store metadata, final QA, release builds.

| Prompt | Scope | Status |
|---|---|---|
| M11-P01 | Icons, launch & privacy manifest | ⬜ |
| M11-P02 | Performance & stability QA | ⬜ |
| M11-P03 | App Store metadata & screenshots | ⬜ |
| M11-P04 | Release candidate | ⬜ |
