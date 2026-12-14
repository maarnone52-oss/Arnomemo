# M02-P03 Library Browser UI — Plan

> Native execution (owner said "Via"). Superpowers: TDD, independent review, verification (CI + screenshots).

**Goal:** Browse the saved photos: newest first, tap one to see it large with its details, and delete it only after a confirmation.

## Design
- Grid in Characters shows photos **newest first**. Tapping a photo opens **Photo detail** (pushed in the section's navigation stack).
- Photo detail: the photo large (upright, downscaled to at most 2048 px off the main thread), then below it (owner rule) its details — size in pixels and megapixels, format, date added, "Saved without location" — and a red "Delete photo" button.
- Every delete (grid "×" or detail button) asks first: "Delete this photo? It will be removed from this device." → Delete / Cancel. After deleting from the detail, the app returns to the grid.
- `PhotoDetails` (pure, testable) formats the details for the current locale.
- Debug launch argument `-ArnoOpenFirstPhoto` opens the newest photo's detail (CI screenshot).

## Tests first
- Model: `newestFirst` order; `largeImage(for:)` keeps the aspect ratio, never exceeds 2048 px, `nil` for an unknown photo.
- `PhotoDetails`: "3024 × 4032", "12.2 MP" (en) / "12,2 MP" (it), format names, date text uses the given locale.
- Launch option parsing.
