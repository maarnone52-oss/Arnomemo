# M00-P03 Core Utilities — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (native execution; the owner said "Via" for M00-P03). Steps use checkbox syntax.

**Goal:** Give every module three small shared utilities: on-device logging with privacy, stable error codes, and injectable identifier generation — without adding features beyond what existing code uses.

**Architecture:** New Foundation-only root module `ArnomemoDiagnostics` (logging contract + error codes). Every other ArnomemoKit module depends on it. `IdentifierGenerator` lives in Domain next to the identifiers it creates. The only Apple-specific piece, an `os.Logger` adapter, lives in the app's `Platform/` layer. `ReminderLifecycle` is the first user of the logger.

**Tech Stack:** Swift 6 (package), Swift Testing, `os.Logger` (unified logging, stays on the device) in the app only.

**Spec:** ROADMAP row M00-P03 "Core utilities: logging (on-device), errors, identifiers" + permanent constraints in `ARCHITECTURE.md`.

## Global Constraints

- 100% offline; logs never leave the device (no uploaders, no files sent anywhere, no analytics).
- Privacy: reminder titles, character names and any user text are never logged; dynamic values are private (redacted) unless explicitly marked public.
- Package code: Foundation + allowed sibling modules only; Linux CI must stay green.
- Preserve UI, existing tests (update only the architecture expectations that this prompt intentionally changes), CI, iOS 17 / macOS 14.
- Do not start M00-P04.

## Dependency map after this prompt

| Module | May import |
|---|---|
| ArnomemoDiagnostics | Foundation |
| ArnomemoDomain | Diagnostics |
| ArnomemoPersistence | Diagnostics, Domain |
| ArnomemoScheduling | Diagnostics, Domain, Persistence |
| ArnomemoTemplates | Diagnostics, Domain |
| ArnomemoCharacters | Diagnostics, Domain |
| ArnomemoAnimation | Diagnostics, Domain, Templates |

## Review Focus

1. A failed activation is logged with its error code but **without** the reminder title. Task 3.
2. Private metadata is redacted in every textual rendering of a log event. Task 1.
3. Every error case in every module has a unique, well-formed code (`ABC-123`), so a code in a log points to exactly one cause. Task 2.
4. Sequential identifiers are deterministic and distinct, also under concurrent use. Task 1.
5. Logging can never throw or crash a caller (non-throwing API, `NullLogger` default). Tasks 1, 3.

---

### Task 1: Diagnostics module + identifier generation

**Produces:** `LogLevel` (`debug < info < notice < error < fault`), `LogCategory` (string-backed; `.app`, `.scheduling`, `.persistence`, `.templates`, `.characters`, `.animation`), `LogValue` (`.public(String)`, `.private(String)`), `LogEvent(level:category:name:metadata:)` with `redactedDescription`, `protocol EventLogger: Sendable { func log(_:) }`, `NullLogger`, `DiagnosticsModule.descriptor`; in Domain: `protocol IdentifierGenerator: Sendable { func makeUUID() -> UUID }`, `SystemIdentifierGenerator`, `ReminderID(using:)`, `CharacterID(using:)`; TestSupport: `RecordingLogger`, `SequentialIdentifierGenerator`.

- [ ] Tests: level ordering; redaction (`"<private>"`), public values shown, metadata sorted by key; event names must be lowercase dotted (`reminder.activated`); sequential UUIDs `…0001`, `…0002`, distinct across 100 concurrent calls; IDs built from a generator.

### Task 2: Error codes

**Produces:** `ErrorCode(domain:number:)` → `"SCH-002"`, `isWellFormed` (3 uppercase ASCII letters, 1…999); `protocol CodedError: Error { var code: ErrorCode { get } }`; conformances: Domain `DOM`, Persistence `PER`, Scheduling `SCH`, Lifecycle `LIF` (wrapped errors forward the inner code), Templates `TPL` (validation 001–099, catalog 101–199), Characters `CHR`, Animation `ANI`.

- [ ] Test lists one value per case of every error enum; asserts all well-formed and unique; lifecycle forwards inner codes.

### Task 3: Lifecycle logging + app adapter

**Produces:** `ReminderLifecycle(…, logger: any EventLogger = NullLogger())`; events `reminder.activated` / `reminder.deactivated` (info, public reminder ID + event ID), `reminder.activation_failed` / `reminder.deactivation_failed` (error, public code); app `Platform/OSLogEventLogger.swift` (subsystem = bundle ID, category = `LogCategory`, private values with `privacy: .private`); `ArnomemoApp` logs `app.launched`.

- [ ] Tests: success logs ID but not title; failure logs code; no event ever contains the title text.
- [ ] App tests: level → `OSLogType` mapping; adapter logs without crashing.

### Task 4: Boundaries, CI, docs, review

- [ ] Package.swift, `verify_foundation.py` allowed map, `ArchitectureManifest` (7 modules), `ArchitectureTests` (Diagnostics is the root).
- [ ] ARCHITECTURE (Diagnostics row, logging & privacy policy, error-code table, identifiers), AGENTS rule, ROADMAP ✅, DevelopmentLog.
- [ ] Reviewer subagent, fixes, CI on iOS/macOS/Linux, commit, push.
