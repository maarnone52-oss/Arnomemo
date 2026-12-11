# ARNOMEMO Roadmap

12 milestones (M00–M11) × 4 prompts = **48 prompts**. **MVP target: M08.**

> **Alignment pending (M00-P02):** the owner's approved 12-milestone list is
> not yet available in this repository (no Notion access from development
> sessions). Titles M01–M11 below are still the M00-P01 *proposal*; the
> M00-P02 scope already reflects the approved prompt. Replace the titles
> (here and in `Core/Roadmap.swift`, kept in sync by
> `Scripts/verify_foundation.py`) as soon as the approved list is supplied.
Every prompt must respect the permanent constraints in `ARCHITECTURE.md` (100% offline, native Swift, no AI/ML, no networking).

Status legend: ✅ done · 🟡 partial · ⬜ planned

## M00 — Project Foundation

Repository, multiplatform Xcode project, development screen, docs, smoke tests, CI.

| Prompt | Scope | Status |
|---|---|---|
| M00-P01 | Foundation: project, folders, dev screen, docs | ✅ |
| M00-P02 | Module boundaries & contracts (ArnomemoKit package, domain types, service protocols, test doubles) | ✅ |
| M00-P03 | Core utilities: logging (on-device), errors, identifiers | ⬜ |
| M00-P04 | Foundation review & M01 readiness | ⬜ |

## M01 — Design System & App Shell

Colors, type scale, spacing, components; navigation shell for iPhone, iPad and Mac.

| Prompt | Scope | Status |
|---|---|---|
| M01-P01 | Design tokens (color, type, spacing) | ⬜ |
| M01-P02 | Reusable components & accessibility baseline | ⬜ |
| M01-P03 | App shell & navigation (iOS/macOS) | ⬜ |
| M01-P04 | Design system review & snapshot previews | ⬜ |

## M02 — Local Photo Import & Library

Import photos with PhotosPicker / file importer, store them locally, browse them.

| Prompt | Scope | Status |
|---|---|---|
| M02-P01 | Photo import (PhotosPicker, file importer) | ⬜ |
| M02-P02 | Local storage model (app container) | ⬜ |
| M02-P03 | Library browser UI | ⬜ |
| M02-P04 | Import edge cases, memory limits, tests | ⬜ |

## M03 — Manual Texture Mapping Editor

User manually positions, scales, rotates and masks a photo region (e.g. a face) — no automatic detection.

| Prompt | Scope | Status |
|---|---|---|
| M03-P01 | Editor canvas & gestures | ⬜ |
| M03-P02 | Mask shapes & manual alignment guides | ⬜ |
| M03-P03 | Texture extraction (Core Graphics) | ⬜ |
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

## M07 — Playback, Timeline & Local Audio

Play/pause/scrub, timeline, bundled or user-imported local audio (AVFoundation).

| Prompt | Scope | Status |
|---|---|---|
| M07-P01 | Playback controller | ⬜ |
| M07-P02 | Timeline UI | ⬜ |
| M07-P03 | Local audio sync (AVFoundation) | ⬜ |
| M07-P04 | Playback tests | ⬜ |

## M08 — MVP Integration & Offline Export — 🎯 MVP

End-to-end flow: photo → mapping → template → playback → export video/image offline (AVAssetWriter). MVP TARGET.

| Prompt | Scope | Status |
|---|---|---|
| M08-P01 | End-to-end flow integration | ⬜ |
| M08-P02 | Offline video export (AVAssetWriter) | ⬜ |
| M08-P03 | Project save/load | ⬜ |
| M08-P04 | MVP verification & TestFlight build | ⬜ |

## M09 — Template Library Expansion

More templates, template picker, per-template options.

| Prompt | Scope | Status |
|---|---|---|
| M09-P01 | Template picker UI | ⬜ |
| M09-P02 | Templates batch 2 | ⬜ |
| M09-P03 | Per-template parameters | ⬜ |
| M09-P04 | Library tests | ⬜ |

## M10 — Accessibility, Localization & Polish

VoiceOver, Dynamic Type, Reduce Motion, Italian/English localization, visual polish.

| Prompt | Scope | Status |
|---|---|---|
| M10-P01 | Accessibility audit & fixes | ⬜ |
| M10-P02 | Localization (it, en) | ⬜ |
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
