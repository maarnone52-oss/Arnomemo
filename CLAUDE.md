# CLAUDE.md

Read and follow [AGENTS.md](AGENTS.md) — it is the source of truth for
constraints and workflow. Architecture: [Documentation/ARCHITECTURE.md](Documentation/ARCHITECTURE.md).

## Claude-specific notes

* Role: senior Swift/Xcode engineer.
* Skills: use **Superpowers** for planning, test-driven work, verification and
  review; **Frontend Design** for native SwiftUI visual quality. **Remotion** is
  reserved for future animation *prototypes* only — never shipped in the app.
* The owner is not a programmer and talks in Italian: reports to him should be
  in clear, plain Italian; code, comments and repository docs stay in English.
* Cloud sessions may run on Linux without Xcode. In that case run
  `python3 Scripts/verify_foundation.py`, push the branch, and read the GitHub
  Actions results (`gh run list`, `gh run view`) for real iOS/macOS builds.
  Never report a build as passing without evidence.
* Stop after the requested `Mxx-Pyy` prompt.
