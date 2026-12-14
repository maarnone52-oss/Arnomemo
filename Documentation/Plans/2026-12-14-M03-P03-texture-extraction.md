# M03-P03 Texture Extraction (Core Graphics) — Plan

> Native execution (owner said "Via"). Superpowers: TDD (RED on CI before
> GREEN), independent review, CI + screenshots before PASS.

**Goal:** "Save cut-out" turns the placed, masked photo into a transparent
PNG texture (512 px on the frame side), cut from the full-resolution file
with soft (anti-aliased) edges, and saves it on the device with the recipe
that made it. Saved cut-outs appear in Characters. No location, no
networking, no detection.

## Global constraints
Offline; Swift 6; Foundation-only package; Core Graphics + ImageIO in the
app; en + it; controls below what they change; `MaskLayout.contains` stays
the single source of truth for the shape (from the P02 review).

## Task 1 — Cut-out plan (package `ArnomemoCharacters`, Linux-tested)
`Cutout.swift`:
* `CutoutPlan(photoSize:placement:mask:textureSide:)` (typed throws
  `EditorGeometryError`; side < 16 → CHR-102). Output = the mask's
  bounding box in a `textureSide` frame (oval 512 → 369 × 482 px).
  `photoPoint(outputX:outputY:)` maps output pixels (top-left origin) to
  photo pixels exactly like `EditorCanvas` (placement is resolution
  independent, so any decoded size of the same photo works).
  `alpha(x:y:)` = 4 × 4 supersampled coverage of `MaskLayout.contains`;
  `alphaMask()` = W × H bytes, top row first.
* `CutoutRecipe` (Codable: photo UUID, placement, mask, texture side,
  created date) — enough to cut again later.
* `StoredCutout`, `CutoutStoreError` (CHR-201 storage unavailable, CHR-202
  not found), protocol `CutoutStore`.

## Task 2 — Extraction (app, Core Graphics)
`TextureExtractor`: decode the photo upright from its file at the size the
cut-out needs (never more than the file, at least 256 px), draw it through
the plan's mapping (high interpolation), clip with the alpha mask, encode a
PNG with alpha and no metadata.
Tests: quadrant colours land where expected (identity, 90° rotation),
oval corners transparent / centre opaque / edge partial, PNG keeps alpha and
size, extraction from a file equals rendering.

## Task 3 — Storage & UI
* `FileCutoutStore` (actor): `Application Support/Cutouts/<id>.png` +
  `index.json`, atomic writes, iOS file protection, excluded from backup.
* `CutoutLibraryModel` (`@Observable @MainActor`, owned by the App):
  load, save (busy-guarded), delete, newest first.
* Editor: "Save cut-out" below the controls; afterwards a preview of the
  saved texture on a checkerboard and "Cut-out saved.".
* Characters: a "Cut-outs" row of saved textures above Photos.
* Decision (M02-P04 readiness): deleting a photo **keeps** its cut-outs
  (they are independent copies).

## Review focus
1. Huge photos: decode only what is needed (memory).
2. EXIF-rotated photos: editor and cut-out use the same upright image.
3. Mask edge quality (no jaggies) and transparency outside.
4. Saving twice quickly (busy guard), saving when the disk is full.
5. Preview colours vs saved PNG colours (sRGB).
