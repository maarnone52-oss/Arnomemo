# M00-P04 Foundation Review & M01 Readiness — Plan

> Executed natively (owner said "Via"). Superpowers: whole-branch review by an independent reviewer, TDD for every code change, verification before completion.

**Goal:** Close milestone M00: an independent review of the whole foundation, fix what matters before UI work starts, and record the decisions M01 needs.

## Tasks

1. **Whole-branch review** (reviewer subagent, read-only, HEAD 3908b68).
2. **Fix re-activation order** (TDD): if re-scheduling or saving fails, the previous alarm and record stay intact; log `reminder.compensation_failed` and `reminder.previous_cancel_failed`. Tests: `reactivateSchedulingFailureKeepsOldEvent`, `reactivateSaveFailureKeepsOldEvent`, `compensationFailureLogged`.
3. **Swift 6 mode** for app and test targets (`SWIFT_VERSION = 6.0`); CI must stay green on iOS and macOS.
4. **Offline guard**: forbid WebKit, SafariServices, remote push registration, NaturalLanguage, Speech, CreateML, FoundationModels in Swift sources.
5. **Hygiene**: CI `actions/checkout@v5` (Node 24); smoke test no longer hard-codes the step code; logging adapter test no longer uses a "title" key.
6. **Docs**: README status/commands; ARCHITECTURE "M01 readiness" table (design-system folder, colors, navigation, localization, Swift mode, test doubles, open product question); approved HTML previews stored in `Documentation/Previews/`; ROADMAP ✅; DevelopmentLog.
7. **Owner questions** (not decided by the agent): product definition (reminders vs. photo-animation export, notifications milestone); UI source language.
