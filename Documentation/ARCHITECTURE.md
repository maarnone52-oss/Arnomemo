# ARNOMEMO Architecture

## Product in one line

ARNOMEMO is an offline reminder app whose reminders are performed by
characters the user builds from their own photos: the user manually maps part
of a photo (for example a face) onto a character that moves through
deterministic animation templates — inspired by Nintendo's Face Raiders, but
with manual mapping instead of automatic detection.

## Permanent constraints (apply to every milestone)

| Rule | Meaning in practice |
|---|---|
| 100% offline | No runtime networking of any kind. No `URLSession`, `Network`, sockets, web views loading remote content. macOS entitlements contain **no** network keys. |
| Native only | Swift, SwiftUI, SpriteKit, Core Graphics, AVFoundation, PhotosUI. Supported public Apple APIs only. No third-party runtime dependencies. |
| No AI / ML | No Core ML, Vision face detection, generative models or external APIs. Texture mapping is **manual**. |
| Deterministic animation | Templates are data (keyframes, easing, paths) evaluated on a fixed timestep. Same input ⇒ same frames. No unseeded randomness. |
| No backend / cloud / analytics | No accounts, telemetry, crash uploaders, CloudKit or iCloud sync. |
| Dev tools ≠ runtime | GitHub (code, CI) and Notion (planning) are development tools only; nothing in the app talks to them. |

`Scripts/verify_foundation.py` scans Swift sources for forbidden APIs and
runs in CI on every push.

## Project layout

```
ARNOMEMO.xcodeproj        Xcode 16 project (file-system synchronized groups)
App/                      UI layer: @main, scenes, ArchitectureManifest (composition root later)
Core/                     App metadata only (AppInfo, Roadmap, OfflinePolicy) — not the domain
Features/                 UI layer: one folder per feature (Development/ for now);
                          Features/DesignSystem/ will hold tokens and shared components (M01)
Services/                 App-side service composition (wiring real implementations, M02+)
Platform/                 Platform Integration layer: iOS/macOS adapters
Resources/                Assets.xcassets, later bundled templates
Tests/ARNOMEMOTests/      App tests (Swift Testing), hosted by the app
Packages/ArnomemoKit/     Local Swift package: platform-independent modules
  Sources/ArnomemoDiagnostics  (logging contract, error codes — root module, M00-P03)
  Sources/ArnomemoDomain       Sources/ArnomemoPersistence  Sources/ArnomemoScheduling
  Sources/ArnomemoTemplates    Sources/ArnomemoCharacters   Sources/ArnomemoAnimation
  Sources/ArnomemoTestSupport  (doubles + contract suites, never linked into the app)
  Tests/ArnomemoDiagnosticsTests  Tests/ArnomemoDomainTests  Tests/ArnomemoContractTests
Config/                   Entitlements (macOS sandbox, no network)
Documentation/            Architecture, roadmap, development log, plans
Scripts/                  Platform-independent verification (structure, offline policy, boundaries)
.github/workflows/        CI (development only)
```

Files added inside `App/ Core/ Features/ Services/ Platform/ Resources/`
join the app target automatically; files in `Tests/` join the test target.
Package modules are declared in `Packages/ArnomemoKit/Package.swift`.

## Targets

| Target | Type | Platforms | Minimums |
|---|---|---|---|
| ARNOMEMO | Application (single multiplatform target), links product `ArnomemoKit` | iPhone, iPad, Mac (native, not Catalyst) | iOS 17.0, macOS 14.0 (provisional) |
| ARNOMEMOTests | Unit tests, hosted by the app | same | same |
| ArnomemoKit (package) | 7 library targets + TestSupport + 2 test targets | iOS, macOS, **and Linux in CI** | iOS 17, macOS 14 |

Bundle ID `it.arnone.arnomemo` is a placeholder; set your own Team and bundle
ID in *Signing & Capabilities* before running on a device.

## Modules (M00-P02, extended in M00-P03)

The eight boundaries requested for M00-P02 map to code as follows; M00-P03
added the cross-cutting **Diagnostics** root module.

| Boundary | Where | Responsibility | May depend on |
|---|---|---|---|
| **Diagnostics** (M00-P03) | `ArnomemoDiagnostics` | Logging contract (`LogEvent`, `LogLevel`, `LogCategory`, `LogValue`, `EventLogger`, `NullLogger`), error codes (`ErrorCode`, `CodedError`), `ModuleDescriptor` | Foundation only |
| **Domain** | `ArnomemoDomain` | Value types and rules: `Reminder`, `ReminderSchedule` (`once(at:)`, `daily(at:)`) and `nextOccurrence`, `TimeOfDay`, identifiers (`ReminderID`, `ScheduledEventID`, `CharacterID`, `TemplateID`) and `IdentifierGenerator`, `CharacterReference`, `DateProvider`, `DomainValidationError` | Diagnostics |
| **Persistence** | `ArnomemoPersistence` | `ReminderRecord`, `ReminderRepository` contract, `PersistenceError` | Diagnostics, Domain |
| **Scheduling** | `ArnomemoScheduling` | `ReminderScheduler` contract (schedule / cancel / list), `SchedulingError`, `ReminderLifecycle` (keeps stored records and scheduled events consistent, logs outcomes) | Diagnostics, Domain, Persistence |
| **Template Catalog** | `ArnomemoTemplates` | `TemplateDescriptor` (frame rate, frame count), `TemplateCatalog` contract, errors | Diagnostics, Domain |
| **Character Editor** | `ArnomemoCharacters` | `CharacterLibrary` contract (read access to user characters), errors. The editor UI and texture storage come in M03 | Diagnostics, Domain |
| **Photos** (M02-P01/P02) | `ArnomemoPhotos` | `PhotoFormat` (JPEG, HEIC, HEIF, PNG), `PhotoCandidate`, `PhotoImportPolicy` (≤ 50 MB, sides 64…12 000 px), `PhotoImportError` (`PHO-001…006`); `PhotoID`, `StoredPhoto`, `NewPhoto`, `PhotoLibrary` contract, `PhotoLibraryError` (`PHL-001…004`) | Diagnostics, Domain |
| **Animation Engine** | `ArnomemoAnimation` | `AnimationRequest`, `PlaybackState`, deterministic `PlaybackStateMachine`, `FrameClock`, `AnimationPlayer` contract | Diagnostics, Domain, Templates |
| **Platform Integration** | app `Platform/` | Real implementations of the contracts using Apple frameworks (notifications, SwiftData/files, SpriteKit, PhotosUI). So far: `OSLogEventLogger` (M00-P03) | any ArnomemoKit module + Apple frameworks |
| **UI** | app `App/`, `Features/` | SwiftUI screens and view state; talks only to contracts | any ArnomemoKit module + Platform |

### Dependency directions

```
                 ┌──────────── UI (App/, Features/) ────────────┐
                 ▼                                               ▼
        Platform Integration (Platform/) ──implements──▶  contracts below
                 │
   ┌─────────────┼──────────────┬───────────────┬──────────────┐
   ▼             ▼              ▼               ▼              ▼
Scheduling ─▶ Persistence   Animation ─▶ Templates      Characters
   │             │              │           │                │
   └─────────────┴──────────────┴─────┬─────┴────────────────┘
                                      ▼
                                   Domain
                                      ▼
                                 Diagnostics  (Foundation only)
```

Every module above Domain also imports Diagnostics directly (for logging
and error codes); the arrows are omitted for readability.

Arrows point from the depending module to its dependency; there are no
cycles. Enforcement, three layers deep:

1. **Compiler** — SPM targets can only import declared dependencies.
2. **Script** — `Scripts/verify_foundation.py` fails if a package file
   imports anything except Foundation and its allowed sibling modules
   (so no SwiftUI, SpriteKit, SwiftData, UIKit, AppKit, UserNotifications).
3. **Tests** — `ArchitectureTests` (app) checks the linked module graph on
   iOS and macOS; the package's tests also run on **Linux**, which proves the
   contracts use no Apple-only frameworks.

### Data ownership

| Data | Owner (source of truth) | Others hold |
|---|---|---|
| Reminder (title, schedule, character, template) | Persistence (`ReminderRecord`) | value copies |
| Scheduled system event | the OS scheduler, reached only through `ReminderScheduler` | its `ScheduledEventID`, stored in `ReminderRecord` |
| Consistency between the two | `ReminderLifecycle` | — |
| Characters and their photo textures | Characters module (stored on device, M03) | `CharacterID` / `CharacterReference` |
| Templates | Template Catalog (bundled read-only resources) | `TemplateID` / `TemplateDescriptor` |
| Playback state | the `AnimationPlayer` instance (via `PlaybackStateMachine`) | snapshots of `PlaybackState` |
| User photos | never leave the device; only the Characters module and the Character Editor UI read them | — |

### Logging and privacy (M00-P03)

* Code logs **structured events** (`LogEvent`): a stable lowercase name such
  as `reminder.activated`, a level, a category and metadata. There are no
  free-form messages, so user text cannot slip in by accident.
* Every metadata value is explicitly `.public` or `.private`. Public is
  allowed only for non-personal values: random identifiers, error codes,
  app version. **Reminder titles, character names, photo data and any user
  text are never logged**, not even as private.
* The app's `OSLogEventLogger` writes to Apple's unified log (`os.Logger`)
  with `privacy: .private` for private values. Unified logs stay on the
  device; the app never reads them back (`OSLogStore` is forbidden by the
  verify script), exports or uploads them.
* Public metadata includes `ScheduledEventID`s, so the scheduler contract
  requires that event IDs never contain user text (checked by
  `ReminderSchedulerContract`, proven by a deliberately leaky scheduler).
* Services receive a logger by injection (default `NullLogger`); tests use
  `RecordingLogger` and assert that sensitive text never reached it.

### Error codes (M00-P03)

Every error enum conforms to `CodedError`; logs carry the code, never the
error payload. Codes are permanent: never renumber or reuse one.

| Prefix | Errors | Codes |
|---|---|---|
| DOM | `DomainValidationError` | 001 empty title · 002 title too long · 003 invalid time · 004 invalid template ID · 005 invalid event ID · 006 empty display name |
| PER | `PersistenceError` | 001 not found · 002 storage unavailable · 003 corrupted |
| SCH | `SchedulingError` | 001 permission denied · 002 date in past · 003 unknown event · 004 system failure |
| LIF | `ReminderLifecycleError` | 001 no upcoming occurrence; wrapped errors keep their cause's code |
| TPL | `TemplateValidationError` / `TemplateCatalogError` | 001 empty name · 002 frame rate · 003 frame count / 101 not found · 102 unreadable |
| CHR | `CharacterLibraryError` / `EditorGeometryError` / `CutoutStoreError` | 001 not found · 002 unreadable / 101 invalid photo size · 102 invalid frame size / 201 storage unavailable · 202 not found |
| ANI | `AnimationError` | 001 nothing loaded · 002 invalid transition · 003 frame out of range |
| PHO | `PhotoImportError` | 001 unsupported format · 002 file too large · 003 image too small · 004 image too large · 005 unreadable · 006 location could not be removed |
| PHL | `PhotoLibraryError` | 001 not found · 002 storage unavailable · 003 corrupted · 004 duplicate · 005 not enough free space |

### Identifiers (M00-P03)

Identifiers are random UUIDs (`SystemIdentifierGenerator`) — never device
identifiers or anything derived from the user. Code that creates IDs can take
an `IdentifierGenerator`; tests use `SequentialIdentifierGenerator` for
deterministic values (`…0001`, `…0002`).

### Error handling

* Every contract uses **typed throws** (`throws(PersistenceError)` etc.), so
  callers see exactly which failures are possible.
* Domain values validate in their initialisers and again when decoding, so
  invalid data cannot exist in memory.
* `ReminderLifecycle` maps lower-level errors into `ReminderLifecycleError`
  and avoids orphan alarms: re-activating cancels the previous event first;
  if saving fails after scheduling, the new event is cancelled again; a
  system event that already vanished is not an error.
* Decoding invalid stored data throws the domain's `DomainValidationError`
  (or `DecodingError`); repository implementations map both to
  `PersistenceError.corrupted`.

### Dependency injection and test doubles

* Services receive collaborators through initialisers (`ReminderLifecycle(
  repository:scheduler:dateProvider:calendar:)`); time comes from
  `DateProvider`, never `Date()` inside logic.
* `ArnomemoTestSupport` provides `InMemoryReminderRepository`,
  `RecordingReminderScheduler`, `FixedDateProvider`, `StubTemplateCatalog`,
  `StubCharacterLibrary`, `FakeAnimationPlayer`.
* **Contract suites** (`ReminderRepositoryContract`,
  `ReminderSchedulerContract`) describe behaviour every implementation must
  have. Real implementations must be added to the contract tests when they
  arrive. A deliberately broken repository test proves the suite has teeth.

### Extension points

| To add… | Do this |
|---|---|
| Real local alarms (M07-P02) | Implement `ReminderScheduler` in `Platform/` (e.g. UserNotifications); run it through `ReminderSchedulerContract` |
| On-device storage (M02+) | Implement `ReminderRepository` in `Platform/` (SwiftData or files); run `ReminderRepositoryContract` |
| Bundled templates (M05) | Implement `TemplateCatalog` reading app resources; extend `TemplateDescriptor` with keyframe data |
| Character editor (M03) | Implement `CharacterLibrary`; texture types stay inside the Characters module |
| SpriteKit playback (M04+) | Implement `AnimationPlayer` in `Platform/`, driving `PlaybackStateMachine` and `FrameClock` |
| Launch-time reconciliation (with the real scheduler) | Compare `scheduledEventIDs()` with stored records; cancel events without a record (covers a failed compensation) and re-activate records whose event vanished |
| Clock-driven playback (M04) | Add a frame-driving entry point to `AnimationPlayer` and a clamping advance so a dropped tick past the last frame still reaches `.finished` |
| New schedule kinds (weekly, …) | Add a case to `ReminderSchedule` with tests for `nextOccurrence` (labelled associated values keep the stored JSON stable; add DST-gap / repeated-hour tests) |
| A new module | Add a target in `Package.swift`, a `…Module.descriptor`, an entry in `verify_foundation.py` and `ArchitectureManifest`, and a row in this document |
| A new error case | Give it the next free code in its prefix, add it to the table above and to `ModuleErrorCodeTests.allErrors()` |
| Logging in a new service | Inject `any EventLogger` (default `NullLogger`), log named events with only public non-personal metadata, test with `RecordingLogger` |

### Deliberately not done yet (no premature abstractions)

No real alarms, persistence, rendering or photo editing; no app-wide DI
container (the composition root arrives with the first real service); no
weekly/custom recurrence; no keyframe model. (Since M00-P04 the app and test
targets also use Swift 6 language mode, like the package.)

## Design system (M01-P01)

Lives in `Features/DesignSystem/`. Everything visual uses these tokens; no
raw colors, sizes or fonts in feature code (except physical proportions such
as the instant-print border, commented where used).

* **Colors** — `ArnoColor` holds exact sRGB values and exposes `.color`.
  The app keeps its own dark look on every device. App tests check every
  text/background pair used in the UI against WCAG AA (4.5:1) and accents
  against 3:1, and that the `AccentColor` asset equals `ArnoColor.accent`.

  | Token | Hex | Use |
  |---|---|---|
  | background | 1B1F3B | screen background |
  | surface | 272C4D | cards, rows |
  | surfaceRaised | 323862 | inputs, chips |
  | textPrimary | F6F7FB | main text |
  | textSecondary | BFC4D9 | secondary text |
  | inkOnLight | 1B1F3B | text on paper / accent / support |
  | paper | F6F7FB | photo frames |
  | accent | FFC94A | primary actions |
  | support | 3FC1C9 | "on" states, landscapes |
  | sky | 6B5BC8 | animation stage |
  | danger | FF8A80 | destructive actions, errors |
  | sidebar | 181C36 | iPad/Mac sidebar (M01-P04) |
  | `Color.arnoHairline` | white 8 % | separators |

* **Type** — `ArnoFont`: Dynamic Type text styles in the rounded design
  (wordmark, title, subtitle, headline, body, bodyEmphasis, label, caption).
* **Spacing** — `ArnoSpacing` 4 · 8 · 12 · 16 · 24 · 36 · 48 pt.
  **Radii** — `ArnoRadius` photo 2 · print 6 · row 10 · card 14 · sheet 20 pt.
  **Layout** — `ArnoLayout` readable column 640, narrow 460, print 340,
  sidebar 200–230, tight gap 2, Mac minimum window 640 × 480 pt.
* **Launch screen** — iOS uses the `LaunchBackground` color (= background
  token) via `Config/Info-iOS.plist`, merged into the generated Info.plist
  (`INFOPLIST_FILE[sdk=iphone*]`), so the app never flashes white.
* **Strings** — `Resources/Localizable.xcstrings`, English source, complete
  Italian translation; the app follows the device language. Literal text:
  `Text("…")`/`LocalizedStringKey`; run-time keys (e.g. milestone titles):
  `L10n.string(_:)`. `verify_foundation.py` fails CI if any entry lacks an
  Italian translation or a milestone title is missing.

### Components (M01-P02)

`Features/DesignSystem/Components/`: `PrimaryButtonStyle`,
`DestructiveButtonStyle`, `CircleIconButton` (label required, grows with
Dynamic Type), `arnoCard()`, `ArnoRow` (stacks vertically at accessibility
sizes), `ArnoChip` (`.isSelected` trait), `SectionLabel` (header trait),
`InlineError`, `PhotoFrame`; toggles are the system `Toggle` tinted with
`support`. `FlowRow` wraps chips. Accessibility baseline in
`Features/DesignSystem/Accessibility.swift`: 44 pt targets,
`ArnoAccessibility.animation(_:reduceMotion:)`, and `ArnoComponentColors`
(every pair is contrast-tested).

A development-only **component gallery** (`-ArnoComponentGallery`, plus
`-ArnoGalleryBottom`) shows every component; the CI screenshot job (manual
runs) captures it in English and in Italian at the largest accessibility
text size. Screenshots are kept in `Documentation/Screenshots/`.

### App shell (M01-P03)

`Features/Shell/`: `AppSection` (Reminders, Characters, Animations,
Settings), `ShellLayout` (tabs on every iPhone; sidebar on a wide iPad and
on Mac; tabs on a narrow iPad split), `AppShell` (`TabView` or
`NavigationSplitView`, selection remembered per window with
`@SceneStorage`, a fresh detail stack per section), `SectionScreen` (honest
empty states that name the milestone bringing each feature; Settings shows
privacy facts and "About ARNOMEMO", which opens the development screen).
`-ArnoSection <id>` opens a section (CI screenshots).
Rule for later milestones: keep navigation and editor state in models owned
above the shell, because an iPad width change rebuilds the layout.

## Photo import (M02-P01)

* Lives in **Characters** (decision applied from the M02 readiness proposal).
  `PhotosPicker` (up to 20) and `fileImporter` (JPEG/HEIC/HEIF/PNG) on
  iPhone, iPad and Mac.
* `Platform/PhotoMetadataReader` (ImageIO) reads type and upright pixel size
  (EXIF orientation) without decoding the full image, and makes thumbnails.
* `Features/Characters/PhotoImportModel` (`@Observable`, main actor) is owned
  by the App and injected through the environment. Reading and checking run
  off the main thread; buttons are disabled with a progress indicator.
* Logs: `photo.import_accepted` (format) and `photo.import_rejected` (code)
  only — never image data, names, paths or locations.
* Debug builds accept `-ArnoSamplePhotos` (drawn squares) for CI screenshots.

## Photo storage (M02-P02)

* **No location is ever stored** (owner decision, 2026-12-13).
  `Platform/PhotoSanitizer` removes the EXIF GPS block, XMP `exif:GPS*` tags
  and IPTC/XMP place fields (city, state, country, sub-location, location
  created/shown). Lossless copy first; otherwise the image is re-written.
  The result is re-checked; if a location remains, the photo is refused
  (`PHO-006`). Photos without location are stored byte for byte.
* `Platform/FilePhotoLibrary` (actor, one instance per folder):
  `Application Support/Photos/<id>.<ext>`, `<id>.thumb.jpg`, `index.json`;
  atomic writes; iOS file protection "until first unlock"; folder excluded
  from iCloud/Time Machine backup; a damaged index is set aside and rebuilt
  from the photo files. Duplicates are refused by SHA-256 of the saved
  (location-free) bytes (`PHL-004`).
* `PhotoImportModel` loads saved photos (with saved thumbnails) at launch,
  imports one photo at a time (low memory), and is "busy" while loading or
  saving so adding and removing cannot race. No photo bytes are kept in
  memory after saving.
* Known limits (backlog): re-writing drops HEIC auxiliary images
  (depth/gain map) and re-compresses at 95 % (only when the lossless copy is
  impossible); the same photo with and without location counts as two.

## Library browser (M02-P03)

* Grid in Characters, **newest first**; tapping opens **Photo detail**
  (`navigationDestination(item:)` in the section's stack): the photo large
  (≤ 2048 px, decoded off the main thread, cancellable), then below it
  (owner rule) size/megapixels, format, date added (locale + locale's
  calendar), "Location: not saved", and "Delete photo".
* Every delete asks first ("Delete this photo? It will be removed from this
  device."). `PhotoImportModel.remove` returns whether it deleted, is
  refused while busy, and marks the model busy; the detail closes only after
  a real delete; if a photo vanishes while open, the screen says so.
* VoiceOver reads sizes as words ("3024 by 4032" / "3024 per 4032"); remove
  is a named action and a context-menu item (disabled while busy).

## Import limits & memory (M02-P04)

* **Free space:** before saving, `FilePhotoLibrary` needs photo size +
  100 MB left (iOS: "important usage" capacity, which counts purgeable
  space; macOS: available capacity). Otherwise `PHL-005` "There is not
  enough free space on this device." Unknown free space → save is tried.
  Free space is the "important usage" capacity on iOS and macOS (it counts
  space the system can free).
* **Orphan clean-up:** on the first healthy index load, files named
  `<uuid>.*` that the index does not know (left by a crash between writing
  a photo and updating the index) are deleted. Other names are never
  touched; names are compared case-insensitively. A damaged **or missing**
  index is rebuilt from the photo files first, so a lost index can never
  lead to photos being swept away.
* **Memory:** launch reads saved thumbnails only (proven: 0 full reads for
  30 photos). The large image is decoded straight from the file
  (`PhotoFileLocating` → `CGImageSourceCreateWithURL`, ≤ 2048 px), never
  read whole into memory. A lost thumbnail is remade from the file the same
  way. Import handles one photo at a time.
* **Messages:** identical problems from one action are shown once with a
  count ("This photo is too small… (3)"), grouped by error code in
  first-seen order (each code has one fixed message). The count is
  translated and VoiceOver says "3 times" / "3 volte".
* Backlog: stop a batch after the first PHL-005; orphan clean-up is not
  logged; the four SwiftUI previews share one temporary folder.

## Character editor: canvas & gestures (M03-P01)

* Entry: Photo detail → "Use for a character" → **Character editor**.
* Manual only: the user places the photo in a square frame; nothing is
  detected. Area outside the frame is dimmed; the frame is outlined.
* Geometry is pure Foundation in `ArnomemoCharacters/EditorGeometry`
  (Linux-tested): `PhotoPlacement` = zoom (1 = photo just covers the frame,
  0.5…10), rotation (radians, clockwise, (−180°, 180°], snaps to quarter
  turns within 3°), offset (photo centre from frame centre, **in frame
  widths**, so a resized frame keeps the picture; clamped so the frame
  centre always shows a point of the photo — any point, even a corner, can
  be centred at any zoom). Zoom and rotation keep the point under the fingers
  still. `photoPoint(forFramePoint:)` / `framePoint(forPhotoPoint:)` are
  exact inverses (used for texture extraction in M03-P03). Non-finite input
  is ignored.
* `TextureEditorModel` (app): gestures are cumulative from their start
  (each update restarts from the placement at the start). Each gesture has
  an ID (`@GestureState`, reset by the system on cancel); when fingers are
  added or lifted the current placement becomes the new start. Buttons zoom
  ×1.25, rotate 15°, arrow keys move 10 pt (Mac: canvas focused), reset.
  The canvas never sits in a scroll view; only the controls scroll.
* Input: drag + pinch + rotate together (touch, trackpad, mouse drag);
  buttons below the canvas (owner rule) with ⌘−, ⌘+, ⌘0; VoiceOver:
  adjustable = zoom, actions rotate left/right/reset, value in words.
* The editor shows the photo decoded from the file at ≤ 2048 px.
  Placement is in that image's coordinates scaled by the fill; mapping to
  the full-resolution file is a ratio (M03-P03). Nothing is saved yet.

## Masks & alignment guides (M03-P02)

* `ArnomemoCharacters/MaskShape`: `MaskShape` (`faceOval`, `circle`,
  `roundedSquare`, `square`; raw values are permanent, they will be saved;
  default face oval). `MaskLayout(shape:frameSize:)` centres the shape in
  the frame, sized from the shorter side (oval 0.72 × 0.94, circle and
  rounded square 0.94 with corner radius 0.18 × side, square 1.0).
  `contains(_:)` is the **single source of truth** for what will be cut
  out (M03-P03); `MaskPath` draws exactly that (tested on sample points).
* `AlignmentGuides`: centre line, eye line (8 % of the mask height above
  the centre) and mouth line (25 % below). Fixed proportions — nothing is
  detected; the user lines the face up by hand.
* Editor: outside the mask is dimmed, the mask is outlined; dashed guides
  with a dark halo and small "Eyes"/"Mouth" labels left of the lines
  (hidden on small frames). Below the canvas: mask chips and a "Guides"
  toggle. Changing the mask never moves the photo. The overlay takes the
  frame side from the canvas (one source).
* For M03-P03 (from review): build the cut-out layout independent of screen
  points (output texture size), add the mask's bounding rect, and
  anti-alias edges (supersampling or a coverage function) — `contains`
  stays the single source of truth.

## Cut-outs: texture extraction (M03-P03)

* `ArnomemoCharacters/Cutout`: `CutoutPlan` (frame = `textureSide` px,
  default 512; output = the mask's bounding box, oval 369 × 482;
  `photoPoint(outputX:outputY:)` like `EditorCanvas`; `alpha` = 4 × 4
  supersampled `MaskLayout.contains`, so edges are soft). `CutoutRecipe`
  (photo UUID, placement, mask, side, date) lets a texture be cut again.
  `CutoutStore` protocol; `CutoutStoreError` CHR-201 / CHR-202.
* `TextureExtractor` (Core Graphics + ImageIO): decodes the photo upright
  from its file (same reader as the editor) at the size needed — at least
  256 px, at most the file and 4096 px — draws it through the inverse of the
  plan's mapping, clips with the alpha mask, encodes a PNG with no metadata
  (sRGB). Off the main thread.
* `FileCutoutStore`: `Application Support/Cutouts/<id>.png` + `index.json`;
  atomic writes, iOS file protection, excluded from backup; damaged list →
  set aside, textures to `Recovered/`; orphan textures swept.
* `CutoutLibraryModel` (App-owned, environment): newest first, one action
  at a time, specific problems. Editor: "Save cut-out" with the result
  below it; Characters: "Cut-outs" row with confirmed delete.
* Decision: deleting a photo keeps its cut-outs (independent copies).

## M03 readiness (recorded in M02-P04)

| Topic | Proposal (confirm at M03-P01) |
|---|---|
| Entry point | Photo detail gets "Use for a character" → opens the editor with that photo; Characters keeps the library as step one. |
| Source image | Editor decodes from the file URL at screen size (same path as the large image); full resolution only for final texture extraction (M03-P03). |
| Contracts | Crop/mask geometry as Foundation value types in ArnomemoKit (`Characters`), stored by photo ID; no image bytes in the domain. |
| Deleting a photo used by a character | Must be decided in M03: block, or warn and keep the character's extracted texture. |

## M02 readiness (recorded in M01-P04)

| Topic | Proposal (confirm at M02-P01) |
|---|---|
| Where photo import lives | Inside **Characters**: the empty state becomes "Add photos" and the library is the first step of making a character (the approved preview has a "New character" card there). No new top-level section. |
| Storage | Photos are copied into the app container (`Application Support/Photos`), excluded from iCloud backup, never synced; no security-scoped bookmarks. |
| Ownership | M02 adds a `PhotoLibrary` contract in ArnomemoKit (Foundation-only) with an on-device implementation in `Platform/`; Characters (M03) reference photos by identifier. |
| State | An app-level `@Observable` model, created by the App and injected through the environment, before the import UI — so state survives the iPad layout rebuild. `LaunchOptions` is read once there. |
| macOS | `PhotosPicker` (macOS 13+) and `fileImporter` (already allowed by `files.user-selected.read-only`); no photo-library usage text needed for the picker. |
| Copy | User-facing text currently names milestones ("M02", "M07"); rewrite before release (backlog, M11). |

## M01 readiness (decided in M00-P04)

| Topic | Decision |
|---|---|
| Design-system code | `Features/DesignSystem/` (inside an existing synchronized group, so files compile into the app with no project edits). Tokens (color, type, spacing) replace `ArnoPalette`, which is then deleted so there is one source of truth; `DevelopmentScreen` switches to the tokens. |
| Colors | Defined in code as tokens; the asset catalog keeps only `AppIcon`, `AccentColor` (= accent token) and `LaunchBackground` (= background token), both checked by tests. The app keeps its own dark look on every device. |
| Navigation | Four sections — Reminders, Characters, Animations, Settings — tab bar on iPhone, sidebar on iPad/Mac. Approved by the owner on 2026-12-13 from `Documentation/Previews/M01-navigation-preview.html`. Controls that adjust a live preview sit **below** it. |
| Localization | **English and Italian** (owner decision, 2026-12-13). Add `Resources/Localizable.xcstrings` in M01-P01 with English as the development (source) language and a complete Italian translation; the app follows the device language. Shared components take `LocalizedStringKey`/`LocalizedStringResource`, never plain `String` for UI text. |
| Swift mode | Swift 6 language mode everywhere (app, tests, package) from M00-P04, before view models and `@MainActor` state arrive. |
| App test doubles | If app tests need `ArnomemoTestSupport`, link that product to the **test target only**. Preview-only fixtures live in the app. |
| Product definition | **Decided by the owner (2026-12-13): a reminder app.** Reminders are fired by local notifications and performed by the user's characters. ROADMAP M07 is now "Reminders & Local Notifications" and M08 integrates animated reminders; offline video sharing stays as M08-P03. |

## Key technical decisions

1. **Single multiplatform target** (`SDKROOT = auto`, `SUPPORTED_PLATFORMS =
   iphoneos iphonesimulator macosx`) — one code base, fewer settings to sync.
2. **Minimum iOS 17 / macOS 14** (provisional) — modern SwiftUI while
   covering most devices.
3. **Swift Testing** for all tests (Xcode 16+ / Swift 6 toolchain).
4. **macOS App Sandbox without network entitlements** enforces the offline
   rule at OS level on Mac.
5. Generated Info.plist (`GENERATE_INFOPLIST_FILE = YES`).
6. **(M00-P02) Local Swift package for boundaries** instead of folders only:
   the compiler enforces dependency directions and the package tests can run
   on Linux. One library product keeps the Xcode project simple.
7. **(M00-P02) Swift 6 language mode + typed throws in the package** —
   strict concurrency (`Sendable` values, actor doubles) and explicit errors
   from the start, where the code is still small.
8. **(M00-P02) Lifecycle compensation** rather than transactions: the OS
   scheduler and on-device storage cannot share a transaction.
9. **(M00-P03) Diagnostics as a separate root module** rather than inside
   Domain: logging and error codes are cross-cutting, and keeping them out of
   Domain keeps the domain about reminders, characters and templates.
   `ModuleDescriptor` (architecture metadata) also lives there because it is
   the only module every other module already imports; a dedicated module
   for one struct would be premature.
10. **(M00-P03) Structured events instead of message strings**, so privacy is
    a property of the API, not of each call site.
11. **(M00-P04) Safe re-activation order**: schedule the new event, save,
    then cancel the old one, so a failure never removes the user's working
    alarm; failed compensations and failed cancellations are logged.
12. **(M00-P04) Swift 6 language mode in the app and test targets.**
