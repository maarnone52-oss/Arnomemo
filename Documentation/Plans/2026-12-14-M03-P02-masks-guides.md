# M03-P02 Mask Shapes & Manual Alignment Guides — Plan

> Native execution (owner said "Via"). Superpowers: TDD (RED observed on CI
> before GREEN), independent review, CI + screenshots before PASS.

**Goal:** the user chooses the shape that will be cut out of the photo
(face oval, circle, rounded square, square) and can show guide lines (eye
line, mouth line, centre line) to line up a face by hand. Manual only:
nothing is detected. Nothing is saved yet (M03-P03).

## Global constraints
Offline, Swift 6, Foundation-only package code, en + it, controls below what
they change, no milestone codes in user-facing copy of the editor.

## Task 1 — Mask geometry (package `ArnomemoCharacters`, Linux-tested)
`MaskShape.swift`:
* `MaskShape: String, CaseIterable, Codable` — `faceOval`, `circle`,
  `roundedSquare`, `square` (raw values are permanent: they will be saved).
  Default `faceOval`.
* `MaskLayout(shape:frameSize:)` in frame-centre coordinates, sized from the
  frame's shorter side `b`: face oval 0.72 b × 0.94 b; circle 0.94 b;
  rounded square 0.94 b with corner radius 0.18 × side; square b.
  `contains(_:)` (the single source of truth for what is cut out in M03-P03).
* `AlignmentGuides`: top, bottom, eye line (8 % of the mask height above the
  centre), mouth line (25 % below), centre x = 0.
* Invalid frame → empty mask (contains nothing).
* Tests: sizes, inside/outside points per shape, shorter side, guides,
  permanent raw values, Codable, invalid frame.

## Task 2 — Editor
* `TextureEditorModel`: `mask` (default face oval), `showsGuides` (default on).
* `MaskPath.path(for:in:)` draws exactly what `MaskLayout.contains` says
  (tested on sample points).
* Canvas: dim outside the mask, outline the mask, dashed guides with small
  "Eyes" / "Mouth" labels. Below the canvas: mask chips and a "Guides"
  toggle (owner rule). VoiceOver: chips are selected/unselected buttons; the
  canvas value names the mask.
* Screenshots: editor en/it/AXXXL now show the face oval with guides.

## Review focus
1. Very small frames (iPhone landscape / AXXXL): guide labels must not cover the face.
2. Chips wrap at large text sizes.
3. Drawn mask and `contains` must agree (P03 cuts with `contains`).
4. Changing the mask never changes the photo placement.
5. Non-square frames (future): mask uses the shorter side.
