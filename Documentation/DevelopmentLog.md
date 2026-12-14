# ARNOMEMO Development Log

Newest entries first. One entry per prompt. Never record a result that was
not actually observed.

---

## 2026-12-14 — M03-P03 Texture Extraction (Core Graphics)

**Branch:** `milestone/03-texture-editor` (work on `tdd/m00-p03`)
**Status:** ✅ PASS (verified on GitHub's macOS 26 / Xcode 26.6 runner — see below)

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-14-M03-P03-texture-extraction.md`.
* TDD: RED run 49327584633 (8 app tests failed; package tests stopped);
  GREEN run 49334095900 (all green except the PNG metadata check: ImageIO
  reports a derived Exif block with the pixel size; the test is now precise:
  no GPS, TIFF or IPTC, Exif only pixel size / colour space).
* Review (independent subagent): Core Graphics chain correct. Fixed with
  tests (review RED run 49394176356; GREEN run 49402094368):
  * decode at most 4096 px (huge photos at high zoom), never upscale;
  * a damaged list is set aside and textures moved to `Recovered/`, so
    saving keeps working; a missing list never deletes textures;
  * textures left by an interrupted save are cleaned up;
  * specific messages for load / save / delete, cleared at each action and
    shown in Characters too; delete asks for confirmation;
  * no double save on a quick double tap; "Cut-out saved." hides after a
    change; VoiceOver reads each cut-out's date.
* A new test for EXIF-rotated photos first failed because the test built
  its rotated JPEG in a way that lost the tag; a separate test proved the
  shared reader turns rotated photos upright, then the file was built like
  the photo-import tests (tag checked) and the cut-out came out upright.
* Accepted: output is sRGB (very saturated Display P3 colours slightly
  clipped); at zoom < 1 the area outside the photo is transparent.

### CI runner
* From 17:40 GitHub cancelled every `macos-15` job before it started (no
  free machine within 15 minutes, 6 attempts). Manual runs can now choose
  the runner (`macos_runner`, default `macos-15`); this prompt was verified
  on **`macos-26` with Xcode 26.6** (iPhone 17 Pro simulator), not on
  Xcode 16.4 as before.

### Verification (observed, run 49402094368, macos-26)
* Linux package 109/109; macOS package 109/109 + app **108/108**; iOS
  device BUILD SUCCEEDED; iOS Simulator app **109/109**.
* Screenshots: the editor saves a cut-out; after a relaunch Characters shows
  it under "Cut-outs" (oval, rotated as placed, on the checkerboard).

---

## 2026-12-14 — M03-P02 Mask Shapes & Manual Alignment Guides

**Branch:** `milestone/03-texture-editor`
**Status:** ✅ PASS

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-14-M03-P02-masks-guides.md`.
* TDD: RED run 49291136507 (6 package + 2 app tests failed as expected);
  GREEN run 49293905646 (package green; the Apple job was cancelled by
  GitHub before running, so evidence comes from the next run).
* Review (independent subagent): approve with changes. Fixed: the overlay
  takes the frame side from the canvas (one source, so the drawn mask can
  never drift from the cut-out layout); dark halo under the dashed guides;
  guide labels moved left of the lines (off the face), capped Dynamic
  Type; toggle tint uses the audited support colour; new tests for guides
  inside every shape and the rounded corner arc. Carried into M03-P03:
  resolution-independent cut-out layout, bounding rect, anti-aliased edges.

* Screenshots showed the mask chips' third row overlapping the "Guides"
  toggle (the wrapping layout mis-measured its height inside the scroll
  view). Fixed: chips and buttons use one row when it fits, otherwise a
  column (`ViewThatFits`); verified on new screenshots (en, it, AXXXL).
  The Mac screenshot step now has an 8-minute limit (it once blocked the job).

### Verification (observed)
* GitHub Actions run 49304287770: Linux package 103/103; macOS package
  103/103 + app **93/93**; iOS device BUILD SUCCEEDED; iOS Simulator app
  **94/94**; screenshots (attempt 3 — GitHub found no free Mac for the
  first two attempts) show the editor with the face oval and guides.
* Backlog: on iPhone the four mask chips take four lines; a 2 × 2 layout
  would be more compact.

---

## 2026-12-14 — M03-P01 Editor Canvas & Gestures

**Branch:** `milestone/03-texture-editor` (from `milestone/02-photo-library`)
**Status:** ✅ PASS (gestures on a real device not verified)

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-14-M03-P01-editor-canvas.md`.
* TDD: RED run 49274429938 (11 package + 6 app tests failed as expected);
  GREEN run 49276554584 (after fixing two compile errors seen in run
  49275868694).
* Review (independent subagent): "changes requested". Fixed with tests
  (review RED run 49280837932; GREEN run 49282378721):
  * the frame centre now always shows a point of the photo instead of a
    fixed ±½-frame limit, so at any zoom even a corner can be centred, and
    pinching near the frame edge no longer slides the photo;
  * every gesture has its own ID (`@GestureState`), so a gesture cancelled
    by the system cannot make the next one jump back;
  * when a finger is added or lifted mid-pinch, the current placement
    becomes the new start (no zoom snap-back, no translation jump);
  * a frame resize during a gesture is not applied twice;
  * the canvas is outside the scroll view (only controls scroll);
  * the photo is drawn only once sizes are known (no full-size flash);
  * macOS: the canvas takes keyboard focus; ⌘= also zooms in;
  * no milestone code in the editor's copy; rotation readout uses the locale.
* Accepted: a slow rotation from 0° stays still until 3° and then jumps
  (snapping), by design.

### Verification (observed)
* GitHub Actions run 49282378721: Linux package 95/95; macOS package 95/95
  + app **90/90**; iOS device BUILD SUCCEEDED; iOS Simulator app **91/91**.
* Not verified: touch/trackpad gestures on a real iPhone, iPad and Mac
  (CI cannot perform gestures).

---

## 2026-12-14 — M02-P04 Import Edge Cases & Memory Limits (M02 complete)

**Branch:** `milestone/02-photo-library`
**Status:** ✅ PASS

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-14-M02-P04-edge-cases.md`.
* TDD: RED run 49245499648 (package `codes` + 4 app tests failed as
  expected; "launch uses thumbnails" already passed and now pins that
  behaviour); GREEN run 49248017909 (all green, with screenshots).
* Review (independent subagent): requirements met, concurrency sound; one
  important finding — a **missing** index returned an empty list, so after a
  new photo the orphan sweep would have deleted older photos. Fixed with
  tests (review RED run 49251920413: 3 tests failed as expected; GREEN run
  49253826406): a missing index is rebuilt from the files before anything
  else; macOS free space now counts purgeable space; a lost thumbnail is
  remade from the file (no full read); the "(n)" count is translated and
  spoken ("3 times" / "3 volte"); orphan names compared case-insensitively;
  the launch test is deterministic (no random sizes).

### What changed
* `PHL-005 notEnoughSpace`: save refused when free space < photo + 100 MB.
* Orphan files from an interrupted save are deleted on first index load.
* Large image and missing thumbnails decoded from the file URL
  (`PhotoFileLocating`); launch reads thumbnails only.
* Identical problems shown once with a count.

### Verification (observed)
* GitHub Actions run 49253826406: Linux package 80/80; macOS package 80/80
  + app **79/79**; iOS device BUILD SUCCEEDED; iOS Simulator app **80/80**.
* Screenshots job (run 49248017909) succeeded.
* Not verified: real device free-space behaviour, real crash mid-save.

### M02 closed
All four prompts ✅. M03 readiness notes are in ARCHITECTURE.md.

---

## 2026-12-14 — M02-P03 Library Browser UI

**Branch:** `milestone/02-photo-library`
**Status:** ✅ PASS

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-14-M02-P03-library-browser.md`.
* TDD: RED run 49234307463 (5 new tests failed as expected, 13 issues);
  GREEN run 49236337923 (all green first time).
* Review (independent subagent): "with fixes". Fixed with tests: a photo
  that vanishes while open shows a message instead of a blank screen, and
  the detail closes through the grid; `remove` returns success, is refused
  while busy and marks the model busy, so a confirmed delete can no longer
  silently do nothing; context-menu/accessibility remove disabled while busy;
  sizes spoken as words (en/it); dates use the locale's calendar; the large
  image decode skips work after cancellation; debug auto-open also fires
  when photos were already loaded.
* Backlog: popover anchoring of the confirmation on iPad; whole-file read
  for the large image (URL-based source in M02-P04).

### Verification (observed)
* GitHub Actions run 49239166961 (manual, with screenshots): Linux package
  80/80; macOS package 80/80 + app **70/70**; iOS device BUILD SUCCEEDED;
  iOS Simulator app **71/71**; screenshots success.
* Screenshot `Documentation/Screenshots/M02-P03-photo-detail-it.png`: the
  newest sample photo large, details below in Italian ("400 × 400 · 0,2 MP",
  "PNG", "14 dic 2026", "Posizione: Non salvata").
* Not verified: the confirmation dialog and the delete-and-return flow by
  screenshot (they need taps); covered by model tests.

---

## 2026-12-13 — M02-P02 Local Photo Storage

**Branch:** `milestone/02-photo-library`
**Status:** ✅ PASS
**Owner decision:** photos are stored **without location** ("Si, no gps").

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-13-M02-P02-photo-storage.md`.
* CI now runs every test step even after an earlier one fails, so RED shows
  package and app failures together.
* TDD: RED run 49156436560 — app: 7 new/updated tests failed as expected;
  package: a test did not compile (key-path argument inside `#expect`, a
  macro limitation) and was rewritten. GREEN run 49158098797: one macOS
  failure — backup exclusion read back as false from a temporary folder.
  Investigated: same result from Application Support (run 49159051609);
  hypothesis "on macOS the exclusion is an extended attribute and reading it
  back via URL values needs Time Machine" confirmed by checking the
  attribute (run 49159903357, green).
* Review (independent subagent): "with fixes". Fixed with tests: location in
  XMP/IPTC now detected and removed (new test with XMP-only GPS and an IPTC
  city), refusal `PHO-006` instead of storing a location; launch-loading race
  removed (model "busy", imports load first); one photo at a time (memory);
  thumbnails saved to disk; damaged index rebuilt from files; FilePhotoLibrary
  run through the library contract steps; `.notFound` on remove drops the
  item. One Swift 6 compile error (non-Sendable static array) fixed.

### Verification (observed)
* GitHub Actions run 49162430666 (manual, with screenshots): Linux package
  80/80; macOS package 80/80 + app **61/61**; iOS device BUILD SUCCEEDED;
  iOS Simulator app **62/62**; screenshots success.
* Screenshots (`Documentation/Screenshots/M02-P02-*.png`): Italian, four
  sample photos saved with "Salvate solo su questo dispositivo, senza
  posizione"; **after relaunching without sample photos, the same four
  photos are still there** (persistence on the simulator).
* Not verified: real iPhone HEIC/Live Photos (location removal on real
  camera files), real Time Machine/iCloud behaviour.

---

## 2026-12-13 — M02-P01 Photo Import

**Branch:** `milestone/02-photo-library` (from `main` = 30107ac)
**Status:** ✅ PASS

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-13-M02-P01-photo-import.md`.
* TDD: package RED run 49149481761 (7 policy tests failed, descriptor check
  failed); package GREEN + app RED run 49149573179 (5 app tests failed as
  expected); GREEN run 49149965643 (tests green).
* Review (independent subagent): "with fixes". Fixed with tests: HEIF
  accepted (`public.heif`); upright size from EXIF orientation (new oriented
  JPEG test); reading/checking/thumbnails moved off the main thread with a
  progress indicator and disabled buttons; visible "×" remove button (44 pt);
  picker/file failures reported as PHO-005; primary image index for HEIC;
  safer log check (only `format`/`code` keys). One compile error on CI
  (typed throws inside a closure) fixed; CI now always prints compiler
  errors and Swift warnings.
* Carried into the M02-P02 plan: write photos to disk immediately (RAM),
  GPS/MakerNote decision, file-size check before reading, duplicates,
  grouped messages.

### Verification (observed)
* GitHub Actions run 49151555831 (manual, with screenshots): Linux package
  75/75; macOS package 75/75 + app **49/49**; iOS device BUILD SUCCEEDED;
  iOS Simulator app **50/50**; no Swift warnings; screenshots success.
* Screenshots (`Documentation/Screenshots/M02-P01-*.png`): Characters empty
  (en) with "Add photos" / "Choose from files"; Italian with four sample
  photos in frames, each with a remove button, the "not saved yet" note,
  the buttons below, and the error for the too-small sample.
* Not verified: the real system photo picker and Files on a device (cannot
  be driven in CI); real HEIC/Live Photo behaviour.

---

## 2026-12-13 — M01-P04 Design System Review & Snapshot Previews — M01 complete

**Branch:** `milestone/01-design-system`
**Status:** ✅ PASS — milestone **M01 complete**.

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-13-M01-P04-design-review.md`.
* TDD: RED run 49136535443 (sidebar token and LaunchBackground tests failed
  as expected). GREEN commit's run was cancelled while queued (macOS runner
  queue) and superseded by the run below.
* Whole-M01 review (independent subagent): "with fixes". Fixed: sidebar
  rows rebuilt like the approved preview (dark selected row, light text,
  yellow icon only when selected — the system List selection could show
  white on yellow on Mac); `ArnoLayout` tokens replace raw layout numbers;
  `ArnoRadius.row`; empty-state header trait on the title only; previews
  comment corrected and iPad preview added; first Mac screenshot in CI;
  README/ARCHITECTURE/ROADMAP updated; "M02 readiness" recorded.
  Deferred: navigation titles in the rounded font (needs UIKit appearance),
  Settings as a Mac ⌘, window, removing milestone codes from user-facing
  copy (before release).

### Done
* `ArnoColor.sidebar` (#181C36), `ArnoLayout`, `ArnoRadius.row`.
* Dark launch screen: `LaunchBackground` asset + `Config/Info-iOS.plist`
  merged into the generated Info.plist (replaces the generic generation key).
* `Features/Shell/Previews.swift`: Xcode canvas previews (en, it, AX sizes,
  iPad).
* Sidebar uses custom `SidebarRow`s with the `.isSelected` trait.

### Verification (observed)
* GitHub Actions run 49138005560 (manual, with screenshots): Linux package
  68/68; macOS package 68/68 + app **42/42**; iOS device BUILD SUCCEEDED;
  iOS Simulator app **43/43** (includes the iOS-only launch-screen test);
  screenshots job success, Mac screenshot step success.
* Screenshots reviewed (`Documentation/Screenshots/M01-P04-*.png`):
  iPhone 0.4 s after launch already shows the dark app (no white); iPad
  sidebar night-blue with the preview's selected style; **Mac** window in
  Italian with the same sidebar, Settings selected and readable.

### Milestone M01 summary
Tokens + string catalog (P01), components + accessibility (P02), app shell
with tabs/sidebar (P03), design review (P04). English and Italian throughout;
every step verified on CI with screenshots on iPhone, iPad and Mac.

---

## 2026-12-13 — M01-P03 App Shell & Navigation

**Branch:** `milestone/01-design-system`
**Status:** ✅ PASS

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-13-M01-P03-app-shell-navigation.md`.
* TDD: RED run 49121831282 (5 tests, 13 issues, as expected); GREEN run
  49122224484 (tests green; screenshot step failed on the iPad lookup).
* Review (independent subagent): "with fixes". Fixed: iPhones always keep
  the tab bar (Plus/Max report a regular width in landscape — the owner's
  iPhone 15 Plus would have switched to a sidebar); a fresh detail stack per
  section; sidebar always visible on iPad (`columnVisibility .all`,
  balanced); launch argument applied once; stored-id fallback moved into a
  tested initializer; empty-state header trait; Characters copy now matches
  the roadmap (photo import in M02); Mac minimum window size; iPad
  simulator lookup fixed and made to fail loudly. These review fixes were
  written together with their tests (no separate RED run).
* iPad screenshot was blank the first time (captured before the first
  launch finished on a freshly booted simulator); the job now warms up.

### Done
* `Features/Shell/` (AppSection, ShellLayout, AppShell, SectionScreen);
  app opens on the shell; 17 new catalog entries (en/it); app tests 40.

### Verification (observed)
* GitHub Actions run 49126132584 (manual, with screenshots): Linux package
  68/68; macOS package 68/68 + app **40/40**; iOS device BUILD SUCCEEDED;
  iOS Simulator app **40/40**; screenshots job success.
* Screenshots reviewed (`Documentation/Screenshots/M01-P03-*.png`): iPhone
  Reminders (en) with the tab bar; iPhone Settings (it); iPad Pro 11"
  portrait (it) with the sidebar visible and Characters selected.

### Backlog (for M01-P04 design review)
* The iPad sidebar uses the system's dark grey instead of the approved
  night-blue sidebar (`#181C36` in the preview).
* The launch screen is the system default (white flash before the dark
  app); give it the background color.
* Settings could also be a Mac Settings window (⌘,).

---

## 2026-12-13 — M01-P02 Reusable Components & Accessibility Baseline

**Branch:** `milestone/01-design-system`
**Status:** ✅ PASS

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-13-M01-P02-components-accessibility.md`.
* TDD: first RED run 49116098364 did not compile (component statics are
  main-actor isolated in Swift 6; tests moved to `@MainActor`); RED run
  49116317149 failed as expected (6 tests, 9 issues). GREEN run 49116679900.
* Review (independent subagent): "with fixes". Fixed: `FlowRow` now wraps
  items wider than a line; the "+" button grows with Dynamic Type; gallery
  uses one enum instead of parallel arrays (verify-script special case
  removed); second AX-size screenshot of the lower gallery; dead trait call,
  test-only extension, caption line limit and unused parameter removed;
  toggle tint added to the contrast pairs. Kept by design: the development
  screen keeps its own approved print (plan updated).
* Backlog from review: toggles in real lists must be labelled with the row
  title (M07); render-based size tests (`ImageRenderer`) if components grow;
  the catalog-check regex is an allowlist — extend it with new components.

### Done
* Components and accessibility helpers (see ARCHITECTURE › Components).
* Component gallery + launch arguments; 17 new catalog entries (en/it).
* App test count 33 (7 new component tests).

### Verification (observed)
* GitHub Actions run 49117894256 (manual, with screenshots): Linux package
  68/68; macOS package 68/68 + app **33/33**, TEST SUCCEEDED; iOS device
  BUILD SUCCEEDED; iOS Simulator app **33/33**; screenshots job success.
* Screenshots reviewed (`Documentation/Screenshots/M01-P02-*.png`): gallery
  in English at default size matches the approved preview; Italian at
  accessibility XXXL — title, chips, row, "+" button, primary and
  destructive buttons and the error message all wrap without clipping.

---

## 2026-12-13 — M01-P01 Design Tokens & String Catalog

**Branch:** `milestone/01-design-system` (from f7d5a1b)
**Status:** ✅ PASS (updated 2026-12-13 14:40). First PARTIAL because GitHub
Actions stopped starting jobs (free minutes of the private repository used
up); the owner then made the repository **public** and the final commit was
verified.

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-13-M01-P01-tokens-and-strings.md`.
* TDD: RED run 49099655930 (token, contrast, AccentColor and Italian tests
  failed; catalog check failed). GREEN run 49099866110 showed one wrong test
  assumption (no `en.lproj` is generated for the source language); test
  fixed to check `developmentLocalization` → run **49100005922 all green**:
  app 26/26 on macOS and iOS Simulator, package 68/68 on Linux and macOS,
  iOS device build.
* Screenshots: a CI job captured English and Italian simulator screenshots
  (run 49100251498, success), but artifact downloads are blocked from this
  session's network; a follow-up prints them into the job log.
* Review (independent subagent): "ready with fixes". Fixed: CI now fails if
  a literal UI string is missing from the catalog (proven by injecting an
  untranslated label); run-time keys marked `extractionState: manual`;
  hairline opacity restored to 8 %; test list cleaned; step code M01-P01
  and current milestone M01. Kept, and disclosed: the details stack spacing
  snapped from 22 to 24 pt (the spacing scale).

### Done
* `Features/DesignSystem/Tokens.swift`: `ArnoColor` (11 tokens, exact sRGB,
  WCAG contrast), `ArnoFont` (Dynamic Type, rounded), `ArnoSpacing`,
  `ArnoRadius`; `Features/DesignSystem/L10n.swift`.
* `Resources/Localizable.xcstrings`: English source, 20 entries with Italian.
* Development screen uses only tokens and catalog strings; `ArnoPalette`
  deleted.
* Verify script: catalog complete in Italian, every milestone title and
  every literal UI string present.
* CI: screenshot job now runs only on manual request (macOS minutes).

### Verification
* Local: `python3 Scripts/verify_foundation.py` → all checks PASS on the
  final commit.
* CI on the final commit: **not run** (Actions blocked by billing). The last
  fully green run (49100005922) covers everything except the review fixes
  (small: one opacity value, catalog metadata, tests, step code, script).

### Verification of the final commit (observed)
* GitHub Actions run 49113756266 on c9ec963 (manual run, with screenshots):
  Linux package 68/68; macOS package 68/68 + app **26/26**, TEST SUCCEEDED;
  iOS device build BUILD SUCCEEDED; iOS Simulator app **26/26**.
* Screenshots (iPhone 16 Pro simulator, decoded from the job log):
  `Documentation/Screenshots/M01-P01-development-en.png` and `-it.png` —
  English and Italian render correctly, layout unchanged.

### Resolved blocker
* Actions minutes: the repository was made public by the owner on
  2026-12-13 (checked first: no secrets, keys or personal e-mail addresses
  in the history; all commits authored as Claude).

---

## 2026-12-13 — Owner decisions after M00 (roadmap revision)

* **Product:** ARNOMEMO is a reminder app (option "a"). ROADMAP M07 →
  "Reminders & Local Notifications" (on-device storage, local
  notifications, notification → animation, launch reconciliation); M08 →
  "MVP Integration: Animated Reminders" (offline video sharing kept as
  M08-P03; TestFlight only when the owner allows sending to Apple).
  `Core/Roadmap.swift`, README, ARCHITECTURE and the app subtitle
  ("Reminders performed by your own characters") updated.
* **Languages:** English and Italian from M01-P01 (string catalog, English
  source, full Italian translation); M10-P02 becomes a translation review.

---

## 2026-12-13 — M00-P04 Foundation Review & M01 Readiness

**Branch:** `milestone/00-project-foundation` (continued from 3908b68)
**Status:** ✅ PASS — milestone M00 complete. Two owner decisions are open
(see below); they do not block M01-P01 tokens but must be settled before
M01 copy and M02.

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-13-M00-P04-foundation-review.md`.
* Whole-branch review by an independent reviewer subagent → "ready for M01
  with fixes" (no critical issues).
* TDD: RED on scratch branch `tdd/m00-p03`, Linux run 49093348989 — three
  new tests failed as expected (re-activation lost the working alarm when
  scheduling or saving failed; failed compensation was not logged).

### Done
* `ReminderLifecycle`: safe re-activation order (schedule → save → cancel
  old); `reminder.compensation_failed` and `reminder.previous_cancel_failed`
  events.
* App and test targets switched to **Swift 6 language mode**.
* Verify script also forbids WebKit, SafariServices, remote push
  registration, NaturalLanguage, Speech, CreateML, FoundationModels.
* CI uses `actions/checkout@v5` (Node 24) — resolves the Node 20 warning
  noted in M00-P01.
* Smoke test no longer hard-codes the step code; adapter test no longer logs
  a "title" key. Development screen shows step M00-P04.
* Docs: README (status, `swift test`, CI, previews), ARCHITECTURE "M01
  readiness" table, plan, ROADMAP ✅. The two HTML previews the owner saw
  (development screen, navigation — navigation approved "for now") are
  stored in `Documentation/Previews/`.

### Deferred (backlog, recorded by the reviewer)
* `Reminder.init` default ID bypasses `IdentifierGenerator` (fine until IDs
  must be deterministic in app code).
* App test target links no package product yet (add TestSupport there when
  view-model tests need it).

### Open questions for the owner
* **Product definition:** code and ARCHITECTURE describe a reminder app with
  animated characters (and the owner approved a "Promemoria" section), but
  the approved roadmap M02–M08 describes photo → mapping → template →
  playback → export and has no milestone for real notifications; README and
  the app subtitle describe "animated photo memories". Needs a decision
  before M01 copy and M02.
* **UI source language:** Italian (as in the approved preview) or English
  with Italian translation.

### Verification (observed)
* Local: `python3 Scripts/verify_foundation.py` → all checks PASS.
* GitHub Actions run 49093604118 (same code as the pushed branch head):
  * Linux `swift:6.1-noble`: ArnomemoKit **68/68 passed**.
  * macOS 15, Xcode 16.4: ArnomemoKit 68/68; app **15/15 passed** in Swift 6
    mode, TEST SUCCEEDED.
  * iOS device generic build (Swift 6 mode): BUILD SUCCEEDED.
  * iOS Simulator (iPhone 16 Pro): app **15/15 passed**.

### Main branch
* Unchanged: no `main` yet; recommendation from M00-P02 still stands.

---

## 2026-12-13 — M00-P03 Core Utilities (logging, errors, identifiers)

**Branch:** `milestone/00-project-foundation` (continued from f6737e3)
**Status:** ✅ PASS

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-13-M00-P03-core-utilities.md`.
* TDD: RED pushed to scratch branch `tdd/m00-p02-red` → Linux run
  49090427009 compiled and failed on assertions (levels, redaction, names,
  categories, codes, identifiers, lifecycle logging); the boundary script
  also failed on the not-yet-allowed Diagnostics imports. GREEN on scratch
  branch `tdd/m00-p03`, run 49090679385.
* Review (independent subagent): "ready with fixes". Fixed: scheduler
  contract now requires event IDs without user text (they are logged as
  public; a deliberately leaky scheduler proves the check), dead code in the
  verify script, no empty `<private>` suffix in os_log lines, debug assert on
  event names, comments/docs. Declined: assert in `ErrorCode.init` (tests
  build malformed codes on purpose; uniqueness/format is covered by tests).

### Done
* New root module `ArnomemoDiagnostics` (Foundation only): structured
  privacy-aware `LogEvent`s, `EventLogger`, `NullLogger`, `ErrorCode`,
  `CodedError`; `ModuleDescriptor` moved here. All modules depend on it.
* Error codes for every error enum (DOM, PER, SCH, LIF, TPL, CHR, ANI) —
  table in ARCHITECTURE.md.
* `IdentifierGenerator` + `SystemIdentifierGenerator`, `ReminderID(using:)`,
  `CharacterID(using:)`; test doubles `SequentialIdentifierGenerator`,
  `RecordingLogger`.
* `ReminderLifecycle` logs activated / activation_failed / deactivated /
  deactivation_failed with IDs and codes only — never titles.
* App: `Platform/OSLogEventLogger` (unified logging, on-device only,
  private values redacted), `app.launched` event at start, architecture
  tests updated to 7 modules, adapter tests; screen shows step M00-P03.
* Verify script: Diagnostics in the allowed map; `OSLogStore`/MetricKit
  forbidden (logs are never read back or shipped).

### Verification (observed)
* Local: `python3 Scripts/verify_foundation.py` → all checks PASS.
* GitHub Actions run 49091190577 (same code as the pushed branch head):
  * Linux `swift:6.1-noble`: ArnomemoKit **65/65 tests passed**.
  * macOS 15, Xcode 16.4: ArnomemoKit 65/65; app tests **15/15 passed**
    (8 foundation + 5 architecture + 2 logging adapter), TEST SUCCEEDED.
  * iOS device generic build: BUILD SUCCEEDED.
  * iOS Simulator (iPhone 16 Pro): app tests **15/15 passed**.
* Not verified: reading the unified log on a real device (no signed device
  run possible while nothing is sent to Apple).

### Notes
* Scratch branches `tdd/m00-p02-red` and `tdd/m00-p03` exist on GitHub;
  this session cannot delete remote branches (HTTP 403). The owner can
  delete them from GitHub → Branches.
* Apple: nothing is sent to Apple while the owner's appeal is pending; CI
  builds are unsigned, so this does not block M00–M07.

---

## 2026-12-11 — M00-P02 Module Boundaries & Contracts

**Branch:** `milestone/00-project-foundation` (continued from 33d0154)
**Status:** ✅ PASS (updated 2026-12-13) — all code, tests and docs done and
verified. Initially PARTIAL because the approved milestone list was not
available; on 2026-12-13 the owner approved the existing M00–M11 titles, and
ROADMAP.md was updated accordingly (pending-alignment note removed).

### Process (Superpowers)
* Plan: `Documentation/Plans/2026-12-11-M00-P02-module-boundaries.md`
  (writing-plans; executed natively in this session).
* TDD: tests + API skeleton pushed to temporary branch `tdd/m00-p02-red`;
  RED observed on Linux CI run 48839611418 (compiled, assertions failed for
  missing behaviour); GREEN on run 48840211381.
* Review: independent reviewer subagent → "ready with fixes". Fixed with
  new RED→GREEN cycles: re-activating a reminder left an orphan alarm (RED in
  run 48841560629), `FrameClock` trapped on infinite/huge input (crash seen in
  run 48841300685), import check missed `public`/`@preconcurrency`/`import
  struct` forms (reproduced locally), descriptors not cross-checked with
  Package.swift, schedule JSON used unstable `_0` keys (labelled now).
  Deferred to backlog: DST-gap tests, clamping advance for M04, playback
  frame-driving entry point, launch-time reconciliation.

### Done
* Local package `Packages/ArnomemoKit` (Swift 6 mode, typed throws,
  Foundation only): Domain, Persistence, Scheduling (+ `ReminderLifecycle`),
  Templates, Characters, Animation (+ `PlaybackStateMachine`, `FrameClock`),
  TestSupport (doubles + `ReminderRepositoryContract`,
  `ReminderSchedulerContract`). Linked into the app via one product.
* App: `App/ArchitectureManifest.swift` + `ArchitectureTests` (module graph on
  iOS/macOS); development screen now shows step M00-P02 (UI otherwise
  unchanged).
* `Scripts/verify_foundation.py`: import rules per module, no external
  packages, Package.swift ↔ descriptors ↔ allowed map, doubles not in app.
* CI: `swift test` on Linux (`swift:6.1-noble`) and on macOS.
* Docs: ARCHITECTURE (modules, directions, data ownership, errors, DI,
  extension points), AGENTS, ROADMAP (M00-P02 row, pending-alignment note).
* Nothing real implemented for alarms, persistence, rendering or photo editing.

### Main-branch recommendation (no change made)
* State: the remote has a single branch, `milestone/00-project-foundation`,
  which GitHub made the default because the repository was empty. No `main`.
  Branch protection/rulesets are unavailable (private repo on the free plan:
  API returns 403 "Upgrade to GitHub Pro").
* Recommended baseline: create `main` at **33d0154** (end of M00-P01, CI
  green, before M00-P02), set it as the default branch, then open a pull
  request `milestone/00-project-foundation → main` to review M00-P02. Merge
  only with the owner's approval. Without protection, rely on the agent rule
  "never push to main / never force-push".

### Verification (observed)
* Local (Linux, no Swift): `python3 Scripts/verify_foundation.py` → all
  checks PASS; boundary checks proven to fail on injected `import SwiftUI`,
  `public import SwiftUI`, `@preconcurrency import SpriteKit`,
  `import struct SwiftData.Query` and a mismatched descriptor.
* GitHub Actions run 48841892692 (same code as the pushed branch head):
  * Linux `swift:6.1-noble` (Swift 6.1.3): ArnomemoKit **43/43 tests passed**.
  * macOS 15, Xcode 16.4: ArnomemoKit 43/43 passed; app `xcodebuild test`
    **13/13 passed** (8 foundation + 5 architecture), TEST SUCCEEDED.
  * iOS device generic build: BUILD SUCCEEDED.
  * iOS Simulator (iPhone 16 Pro): app tests **13/13 passed**.
  * Platform-independent checks job: passed.
* Not verified: signed runs on physical devices; visual review of the
  unchanged development screen.

---

## 2026-12-11 — M00-P01 Project Foundation

**Branch:** `milestone/00-project-foundation`
**Status:** ✅ PASS (builds and tests verified on GitHub Actions, Xcode 16.4)

### Environment inspected
* Repository `maarnone52-oss/Arnomemo` (private) was **empty**: no commits,
  no branches. `main` does not exist yet on the remote.
* Session ran on **Linux x86_64** (cloud): git 2.43, Python 3.13.
  **No Xcode, no Swift toolchain, no Apple SDKs** available locally.

### Done
* Native multiplatform SwiftUI project `ARNOMEMO.xcodeproj` (Xcode 16 format,
  synchronized groups), one app target for iOS/iPadOS 17+ and macOS 14+, plus
  a hosted Swift Testing target and a shared scheme.
* Modular folders: `App/ Core/ Features/ Services/ Platform/ Resources/
  Tests/ Documentation/` (+ `Config/`, `Scripts/`, `.github/`).
* Development screen: an instant-photo "print" (deterministic Canvas
  placeholder image + ARNOMEMO wordmark) on a night-blue table, with subtitle,
  version, milestone, step and platform. Dynamic Type text styles, VoiceOver
  grouping, header trait, Reduce Motion respected (single settle animation).
* Core models: `AppInfo`, `Roadmap` (12 milestones × 4 prompts, MVP = M08),
  `OfflinePolicy`; `PlatformInfo` abstraction; `Services` namespace.
* macOS App Sandbox entitlements **without** network keys.
* Smoke tests (8 Swift Testing tests): identity, version fallback/parsing,
  roadmap shape (12/48), MVP = M08, current = M00-P01, offline policy,
  screen construction.
* `Scripts/verify_foundation.py`: platform-independent structure,
  project-file, roadmap and offline-policy checks.
* GitHub Actions CI (dev tool only): Linux checks + macOS 15 runner building
  and testing on macOS, building for iOS device, testing on iOS Simulator.
* Docs: README, CLAUDE.md, AGENTS.md, .gitignore, ARCHITECTURE, ROADMAP,
  this log.

### Decisions
* Single multiplatform target (not Catalyst), iOS 17 / macOS 14 minimums.
* Swift Testing (Xcode 16+), Swift 5 language mode for now.
* Bundle ID placeholder `it.arnone.arnomemo`; Team must be set in Xcode.
* Milestone titles M01–M11 are a proposal pending owner review.
* Subtitle "Animated photo memories, made on your device" is a placeholder.

### Verification (observed)
* Local (Linux): `python3 Scripts/verify_foundation.py` → 45/45 checks PASS.
* GitHub Actions run 48826184709 on commit 27af5c6, runner macos-15,
  Xcode 16.4, Swift 6.1.2:
  * macOS: `xcodebuild test` → **TEST SUCCEEDED**, 8/8 tests passed.
  * iOS device (generic, unsigned): `xcodebuild build` → **BUILD SUCCEEDED**.
  * iOS Simulator (iPhone 16 Pro): `xcodebuild test` → **TEST SUCCEEDED**,
    8/8 tests passed.
* Not verified: running on a physical iPhone/iPad/Mac with signing (needs
  the owner's Team in Xcode); visual review of the screen (no screenshot
  taken in CI).

### Notes
* Because the repository was empty, GitHub made
  `milestone/00-project-foundation` the default branch. `main` was not
  created or touched; the owner decides how to set it up.
* CI warning: `actions/checkout@v4` targets the deprecated Node 20 runtime
  (non-blocking; review in M00-P02).
* The owner's current Macs (Catalina / High Sierra) cannot run Xcode 16;
  local builds need a newer Mac (e.g. Apple-silicon Mac mini). CI covers
  builds meanwhile.
