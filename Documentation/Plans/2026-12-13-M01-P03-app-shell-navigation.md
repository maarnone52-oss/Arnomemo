# M01-P03 App Shell & Navigation — Plan

> Native execution (owner said "Via"). Superpowers: TDD, independent review, verification (CI + screenshots on iPhone and iPad).

**Goal:** The app opens on the real shell approved in `Documentation/Previews/M01-navigation-preview.html`: four sections — Reminders, Characters, Animations, Settings — as a tab bar on iPhone and a sidebar on iPad and Mac.

**Architecture:** `Features/Shell/`. `AppSection` (enum: id, title, SF Symbol, empty-state text). `ShellLayout.style(horizontalSizeClass:isMac:)` decides tabs vs. sidebar (pure, tested). `AppShell` renders a `TabView` (compact iPhone) or a `NavigationSplitView` (iPad regular, Mac). The selected section is remembered per window (`@SceneStorage`). Sections show honest empty states that say which milestone brings the feature; Settings shows privacy facts and an "About" entry that opens the existing development screen. No fake data.

## Decisions
- iOS 17 baseline: no `.sidebarAdaptable` (iOS 18); the switch is explicit.
- Empty states use design-system components; strings in the catalog (en/it).
- `-ArnoSection <id>` launch argument selects the start section (CI screenshots).
- Component gallery stays reachable with `-ArnoComponentGallery`.

## Tests first
- Section order, ids, symbols; ids round-trip.
- Layout rule: compact iPhone → tabs; regular iPad → sidebar; Mac → sidebar; unknown size class on iPhone → tabs.
- Launch option `-ArnoSection settings` → `.settings`; invalid/missing → `nil`.
- Views construct (shell, every section).

## Verification
CI green; screenshots: iPhone Reminders (en), iPhone Settings (it), iPad sidebar (it).
