# M01-P04 Design System Review & Snapshot Previews — Plan

> Native execution (owner said "Via"). Superpowers: TDD, whole-milestone review, verification (CI + screenshots).

**Goal:** Close M01: fix the two visual differences found in M01-P03, add Xcode previews for every screen and component, review the whole milestone against the approved preview, and record M02 readiness.

## Tasks
1. **Sidebar color** — new token `ArnoColor.sidebar` = `#181C36` (from the approved preview); iPad/Mac sidebar list uses it. Contrast tests: text, secondary text and accent on sidebar.
2. **Launch screen** — no white flash: color asset `LaunchBackground` = background token; iOS Info.plist fragment `Config/Info-iOS.plist` with `UILaunchScreen › UIColorName = LaunchBackground` (merged with the generated Info.plist; the generic launch-screen generation key is removed). Tests: the built app's Info.plist names the color (iOS); the asset equals the background token.
3. **Snapshot previews** — `#Preview`s for shell (iPhone/iPad layouts), each section, gallery, development screen, in English, Italian and an accessibility text size (Xcode canvas; no runtime effect).
4. **Whole-M01 review** by an independent reviewer; fix what matters.
5. **Close M01** — screenshots (iPhone launch → shell, iPad sidebar), ROADMAP ✅, DevelopmentLog, ARCHITECTURE "M02 readiness".
