# M00-P02 Module Boundaries & Contracts — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (native execution chosen: the owner asked for M00-P02 to be completed in one session). Steps use checkbox syntax.

**Goal:** Introduce compile-time module boundaries and minimal, platform-independent domain types and service contracts (reminders, event identifiers, scheduling, cancellation, characters, templates, animation playback), with test doubles and contract tests — no real alarms, persistence, rendering or photo editing.

**Architecture:** A local Swift package `Packages/ArnomemoKit` holds six Foundation-only library targets (Domain, Persistence, Scheduling, Templates, Characters, Animation) plus `ArnomemoTestSupport` (doubles + reusable contract suites). The app target links one product, `ArnomemoKit`. Platform Integration (`Platform/`) and UI (`App/`, `Features/`) stay in the app target, the only place allowed to import SwiftUI/SpriteKit/SwiftData/UserNotifications.

**Tech Stack:** Swift 6 language mode (package), Swift Testing, SPM tools 6.0, Xcode 16.4 on CI, `swift:6.1` Linux container to prove platform independence.

**Spec:** the M00-P02 prompt (Development log entry 2026-12-11) + `Documentation/ARCHITECTURE.md`.

## Global Constraints

- 100% offline; no AI/ML, runtime networking, backend, cloud, analytics, external dependencies.
- Package sources import only `Foundation` and sibling `Arnomemo*` modules allowed by the dependency map.
- iOS 17 / macOS 14 minimums preserved; existing UI, CI and 8 app tests preserved.
- Domain contracts never mention SwiftUI, SpriteKit, SwiftData, UIKit, AppKit, UserNotifications.
- Never commit to `main`, never force-push, never change the default branch.

## Dependency map (allowed imports)

| Module | May import |
|---|---|
| ArnomemoDomain | Foundation |
| ArnomemoPersistence | Domain |
| ArnomemoScheduling | Domain, Persistence |
| ArnomemoTemplates | Domain |
| ArnomemoCharacters | Domain |
| ArnomemoAnimation | Domain, Templates |
| ArnomemoTestSupport | all of the above + Testing |

## Review Focus

1. Saving a reminder fails *after* it was scheduled → the scheduled event must be cancelled (no orphan alarm). Test in Task 3.
2. Deactivating a reminder whose system event already vanished (`unknownEvent`) → still deletes the record. Task 3.
3. Daily reminder at a time already passed today → next occurrence is tomorrow; across the Europe/Rome DST change it keeps wall-clock time. Task 1.
4. Titles made only of spaces/newlines are rejected; titles are stored trimmed. Task 1.
5. Animation commands in the wrong state (play before load, frame beyond the template) → explicit `AnimationError`, never a crash. Task 4.

---

### Task 1: Package skeleton + Domain

**Files:** `Packages/ArnomemoKit/Package.swift`; `Sources/ArnomemoDomain/{Identifiers,Reminder,ReminderSchedule,CharacterReference,DateProvider,ModuleDescriptor}.swift`; `Tests/ArnomemoDomainTests/*`.

**Produces:** `ReminderID(UUID)`, `ScheduledEventID(String) throws`, `CharacterID(UUID)`, `TemplateID(String) throws` (slug `^[a-z0-9]+(-[a-z0-9]+)*$`, ≤ 64), `TimeOfDay(hour:minute:) throws`, `ReminderSchedule { .once(Date), .daily(TimeOfDay) }` with `nextOccurrence(after:calendar:) -> Date?`, `Reminder(id:title:schedule:character:template:) throws` (trimmed title, 1…120 chars), `CharacterReference(id:displayName:)`, `DomainValidationError`, `DateProvider`, `SystemDateProvider`, `ModuleDescriptor(name:dependencies:)`.

- [ ] Write failing tests: title validation & trimming, ID validation, TimeOfDay bounds, `.once` past/future, `.daily` today/tomorrow, DST (2027-03-28 Europe/Rome keeps 08:30), Codable round-trip.
- [ ] RED on Linux CI (stub bodies compile, assertions fail).
- [ ] Implement; GREEN.

### Task 2: Persistence + Templates + Characters contracts

**Produces:** `ReminderRecord(reminder:scheduledEventID:)`, `protocol ReminderRepository` (`save`, `record(for:)`, `allRecords`, `delete`) throwing `PersistenceError {notFound, storageUnavailable, corrupted}`; `TemplateDescriptor(id:name:frameRate:frameCount:) throws` (frameRate 1…120, frameCount ≥ 1, `duration`), `protocol TemplateCatalog` + `TemplateCatalogError`; `protocol CharacterLibrary` + `CharacterLibraryError`.

- [ ] Contract suite `ReminderRepositoryContract.run(makeRepository:)` in TestSupport; run it against `InMemoryReminderRepository`.
- [ ] TemplateDescriptor validation tests; catalog/library stub lookup + `notFound` tests.

### Task 3: Scheduling contracts + ReminderLifecycle

**Produces:** `protocol ReminderScheduler` (`schedule(_:at:) -> ScheduledEventID`, `cancel(_:)`, `scheduledEventIDs()`), `SchedulingError {permissionDenied, fireDateInPast, unknownEvent, systemFailure}`, `struct ReminderLifecycle(repository:scheduler:dateProvider:calendar:)` with `activate(_:) -> ScheduledEventID` and `deactivate(_:)`, `ReminderLifecycleError {noUpcomingOccurrence, scheduling, persistence}`.

- [ ] Contract suite `ReminderSchedulerContract.run(makeScheduler:dateProvider:)`; run against `RecordingReminderScheduler`.
- [ ] Lifecycle tests: happy path, no upcoming occurrence, scheduler failure (nothing saved), save failure (compensating cancel), deactivate with vanished event, deactivate unknown reminder.

### Task 4: Animation playback contract

**Produces:** `AnimationRequest(template:character:)`, `PlaybackState {idle, ready, playing(frame), paused(frame), finished}`, `PlaybackStateMachine` (`load`, `play`, `pause`, `advance(to:)`, `stop`) throwing `AnimationError {nothingLoaded, invalidTransition, frameOutOfRange}`, `protocol AnimationPlayer`, `FrameClock.frame(at:frameRate:)`.

- [ ] Transition-table tests, frame clock determinism, `FakeAnimationPlayer` driven through the contract.

### Task 5: App integration, boundary checks, CI, docs

- [ ] Link `ArnomemoKit` in `project.pbxproj` (XCLocalSwiftPackageReference); `App/ArchitectureManifest.swift` lists module descriptors; app test asserts all 6 modules linked and graph acyclic.
- [ ] Extend `Scripts/verify_foundation.py`: package imports obey dependency map; no UI/platform frameworks in package.
- [ ] CI: `swift test` in `swift:6.1` container + on macOS; existing jobs unchanged.
- [ ] ARCHITECTURE (responsibilities, directions, data ownership, extension points), ROADMAP, DevelopmentLog, main-branch recommendation.
- [ ] Review (superpowers:requesting-code-review), verification-before-completion, commit, push.
