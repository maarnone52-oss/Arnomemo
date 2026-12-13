# M01-P01 Design Tokens & String Catalog — Plan

> Native execution (owner said "Via"). Superpowers: TDD, independent review, verification before completion.

**Goal:** One source of truth for colors, type and spacing, and a working English + Italian string catalog — applied to the existing development screen with no visual change.

**Architecture:** `Features/DesignSystem/` (inside an existing synchronized group). Colors are `ArnoColor` values with exact sRGB components (testable, contrast-checked) exposed as SwiftUI `Color`; type is a set of Dynamic Type text styles in the rounded design; spacing and radii are fixed scales. `ArnoPalette` is deleted. Strings live in `Resources/Localizable.xcstrings` (English source, Italian translation).

## Global constraints

- Look stays as approved: night-blue background, paper white, flash yellow accent, lagoon and sky as supporting colors; the app keeps its dark appearance on every device (decision recorded in ARCHITECTURE).
- Dynamic Type preserved (only text styles, no fixed point sizes for text).
- Every UI string goes through the catalog; every catalog entry has an Italian translation.
- No new dependencies; offline; Swift 6.

## Tokens

| Token | sRGB | Use |
|---|---|---|
| background | #1B1F3B | screen background |
| surface | #272C4D | cards, rows |
| surfaceRaised | #323862 | inputs, chips |
| textPrimary | #F6F7FB | text on background/surface |
| textSecondary | #BFC4D9 | secondary text |
| inkOnLight | #1B1F3B | text on paper / accent |
| paper | #F6F7FB | photo frames |
| accent | #FFC94A | primary actions (= AccentColor asset) |
| support | #3FC1C9 | on states, landscapes |
| sky | #6B5BC8 | stage backgrounds |
| danger | #FF8A80 | destructive actions, errors |
| hairline | white 9 % | separators |

Spacing (pt): 4, 8, 12, 16, 24, 36, 48. Radius (pt): 2 (photo), 6 (print), 14 (card), 20 (sheet), full (capsule).

## Review Focus

1. Text colors must reach WCAG AA (4.5:1) on every background they are used on; accent ≥ 3:1 on the background.
2. The asset catalog's AccentColor must stay equal to the accent token.
3. An untranslated string must fail CI, not ship.
4. The Italian bundle must actually be built into the app (tested from the app bundle).
5. The development screen must look the same after switching to tokens.

## Tasks

1. Tests first (app target): contrast ratios, scales, AccentColor = accent, Italian/English lookups from the built bundle.
2. Script check: catalog parses, source language `en`, every entry has a non-empty translated Italian value.
3. Implement tokens + `L10n` lookup helper; switch `DevelopmentScreen`; delete `ArnoPalette`.
4. Docs (ARCHITECTURE design-system section, AGENTS rules), review, CI, log, push.
