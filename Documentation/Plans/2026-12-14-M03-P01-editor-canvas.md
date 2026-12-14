# M03-P01 Editor Canvas & Gestures — Plan

> Native execution (owner said "Via"). Superpowers: TDD (RED observed on CI
> before GREEN), independent review, CI + screenshots before PASS.

**Goal:** open a saved photo in a character editor and place it by hand in a
square frame: move, zoom and rotate with touch, trackpad, mouse, keyboard
and buttons. No face detection (manual only). Nothing is saved yet (M03-P03).

## Global constraints
Offline, Swift 6, typed throws, Foundation-only package code, no new
dependencies, en + it strings, controls below what they change (owner rule).

## Task 1 — Geometry (package, `ArnomemoCharacters`, Linux-tested)
`EditorGeometry.swift`: `EditorPoint`, `EditorSize`, `PhotoPlacement`
(zoom; rotation in radians; offset of the photo centre from the frame
centre, in **frame widths** so a resized frame keeps the same picture),
`EditorCanvas`, `EditorGeometryError` (CHR-101 invalid photo size, CHR-102
invalid frame size).
* zoom 1 = photo just covers the frame (aspect fill); range 0.5…10.
* rotation normalised to (−180°, 180°], snapped to a multiple of 90° within 3°.
* offset clamped so the photo centre stays inside the frame.
* `pan(by:)` points; `zoom(by:around:)` and `rotate(by:around:)` keep the
  anchor point still; non-finite input ignored; `reset()`.
* `photoPoint(forFramePoint:)` / `framePoint(forPhotoPoint:)` (exact inverse),
  needed for texture extraction (M03-P03).
* Tests: fill scale, anchor stays still, clamps, snapping, normalisation,
  invalid sizes, NaN ignored, round trip of the two mappings, Codable.

## Task 2 — Editor model (app, `Features/Editor`)
`TextureEditorModel` (`@Observable @MainActor`): `configure(photoSize:frameSize:)`
keeps the placement; gestures are cumulative from their start
(`beginGesture`, `updateGesture(translation:magnification:rotation:anchor:)`,
`endGesture`); buttons `zoomIn/zoomOut` (×1.25), `rotateLeft/Right` (15°),
`nudge` (10 pt, arrow keys), `reset`; `zoomText(locale:)`, `rotationText`.
Tests: cumulative gestures, buttons, clamps, nudge, resize keeps placement,
Italian strings, launch option.

## Task 3 — Editor screen
`TextureEditorView`: dark canvas, photo decoded from the file (≤ 2048 px),
area outside the frame dimmed, frame outline; below it: readout, zoom −/+,
rotate left/right, reset (⌘−, ⌘+, ⌘0), hint text. VoiceOver: adjustable
(zoom), value spoken in words. Entry: "Use for a character" in Photo detail.
Debug `-ArnoOpenEditor` (opens the newest photo's editor with a sample
placement) + CI screenshots en/it and AXXXL.

## Review focus
1. Very wide/tall photos (fill scale on the short side).
2. Rotating near 90° snaps, but never fights a deliberate small angle (> 3°).
3. Pinch with one finger lifted mid-gesture (gesture end without update).
4. Frame resize on iPad rotation / Mac window resize keeps the picture.
5. Large text sizes: controls wrap, canvas keeps a usable minimum.
