# M01-P02 Reusable Components & Accessibility Baseline — Plan

> Native execution (owner said "via"). Superpowers: TDD, independent review, verification before completion (CI + screenshots).

**Goal:** The building blocks seen in the approved navigation preview, as SwiftUI components on the M01-P01 tokens, with an accessibility baseline that tests and screenshots can prove.

**Architecture:** `Features/DesignSystem/Components/`. Each component reads only tokens. Accessibility rules live in `ArnoAccessibility` (tap target, motion). A development-only **component gallery** shows every component; CI opens it directly with a launch argument and captures it in English and in Italian at the largest accessibility text size.

## Components (from `Documentation/Previews/M01-navigation-preview.html`)

| Component | Preview equivalent |
|---|---|
| `PrimaryButtonStyle` | yellow "Riproduci di nuovo" button |
| `DestructiveButtonStyle` | red "Elimina promemoria" |
| `CircleIconButton` | yellow round "+" (requires an accessibility label) |
| `ArnoCard` modifier | dark rounded cards |
| `ArnoRow` | reminder row: leading picture, title, subtitle, trailing control |
| `ArnoChip` | animation / character chips (selected = yellow) |
| `SectionLabel` | "Avvisi", "Privacy" group labels |
| `InlineError` | red message under a form field |
| `PhotoFrame` | tilted paper frame for photos and characters (the development screen keeps its own approved print with the heavy wordmark; not migrated, by design) |
| Toggle | system `Toggle` tinted with the support token (no custom control) |

## Accessibility baseline

- Every tappable component ≥ 44 × 44 pt (`ArnoAccessibility.minimumTapTarget`).
- Text only through `ArnoFont` (Dynamic Type); layouts wrap at accessibility sizes (`ViewThatFits` / vertical fallbacks).
- Selected chips expose the `.isSelected` trait; rows combine into one VoiceOver element; icon buttons require a label.
- Motion goes through `ArnoAccessibility.animation(_:reduceMotion:)`, which returns `nil` under Reduce Motion.
- Every component color pair passes WCAG AA (from `ArnoComponentColors.pairs`).
- Live-preview rule (owner preference): controls that adjust a preview sit below it — shown in the gallery.

## Tests first

- Tap-target constants of every component ≥ 44.
- `ArnoChip.traits(isSelected:)` contains `.isSelected` only when selected.
- `ArnoAccessibility.animation` is `nil` under Reduce Motion.
- All `ArnoComponentColors.pairs` ≥ 4.5:1.
- `LaunchOptions(arguments:)` recognises `-ArnoComponentGallery`.
- Catalog check (script) covers the gallery strings.

## Verification

CI green on Linux/macOS/iOS; screenshots of the gallery in English (default size) and Italian (accessibility XXXL), decoded from the job log and reviewed.
