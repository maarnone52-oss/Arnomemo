#!/usr/bin/env python3
"""Platform-independent checks for the ARNOMEMO foundation.

Runs anywhere Python 3 is available (no Xcode needed). It does NOT replace
xcodebuild; it catches structural mistakes and offline-policy violations
early. Usage: python3 Scripts/verify_foundation.py [repo_root]
"""
from __future__ import annotations

import json
import plistlib
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent)
errors: list[str] = []


def check(cond: bool, message: str) -> None:
    print(("PASS  " if cond else "FAIL  ") + message)
    if not cond:
        errors.append(message)


# 1. Required folders and documents.
for folder in ["App", "Core", "Features", "Services", "Platform", "Resources", "Tests", "Documentation"]:
    check((ROOT / folder).is_dir(), f"folder {folder}/ exists")
for doc in ["README.md", "CLAUDE.md", "AGENTS.md", ".gitignore",
            "Documentation/ARCHITECTURE.md", "Documentation/ROADMAP.md", "Documentation/DevelopmentLog.md"]:
    check((ROOT / doc).is_file(), f"{doc} exists")

# 2. Xcode project structure.
pbx_path = ROOT / "ARNOMEMO.xcodeproj/project.pbxproj"
pbx = pbx_path.read_text(encoding="utf-8")
body = re.sub(r"/\*.*?\*/", "", pbx, flags=re.S)
body = re.sub(r'"(?:[^"\\]|\\.)*"', '""', body)
check(body.count("{") == body.count("}"), "pbxproj braces balanced")
check(body.count("(") == body.count(")"), "pbxproj parentheses balanced")
defined = set(re.findall(r"^\s*([0-9A-F]{24})\s*(?:/\*.*?\*/)?\s*=", pbx, flags=re.M))
referenced = set(re.findall(r"\b([0-9A-F]{24})\b", pbx))
check(referenced <= defined, f"every object ID referenced is defined ({len(defined)} objects)")
for folder in ["App", "Core", "Features", "Services", "Platform", "Resources", "Tests"]:
    check(f"path = {folder};" in pbx, f"synchronized group for {folder}/")
check('SUPPORTED_PLATFORMS = "iphoneos iphonesimulator macosx";' in pbx, "target supports iOS + macOS")

scheme = ROOT / "ARNOMEMO.xcodeproj/xcshareddata/xcschemes/ARNOMEMO.xcscheme"
check(scheme.is_file(), "shared scheme exists")

# 3. Plists / JSON parse.
ent = plistlib.loads((ROOT / "Config/ARNOMEMO.entitlements").read_bytes())
check(ent.get("com.apple.security.app-sandbox") is True, "macOS sandbox enabled")
check(not any("network" in k for k in ent), "no network entitlements")
for js in (ROOT / "Resources").rglob("Contents.json"):
    json.loads(js.read_text())
check(True, "asset catalog JSON parses")

# 4. Offline policy: forbidden APIs in Swift sources.
forbidden = [r"\bURLSession\b", r"\bimport\s+Network\b", r"\bimport\s+CoreML\b", r"\bimport\s+Vision\b",
             r"\bimport\s+CloudKit\b", r"\bNWConnection\b", r"\bURLRequest\b", r"https?://"]
swift_files = [p for p in ROOT.rglob("*.swift") if ".build" not in p.parts]
hits = [f"{p.relative_to(ROOT)}: {pat}" for p in swift_files
        for pat in forbidden if re.search(pat, p.read_text(encoding="utf-8"))]
check(not hits, f"no networking/AI APIs in {len(swift_files)} Swift files" + (f" -> {hits}" if hits else ""))

# 5. Roadmap consistency between code and documentation.
roadmap_swift = (ROOT / "Core/Roadmap.swift").read_text()
titles = re.findall(r'Milestone\(number: (\d+), title: "([^"]+)"\)', roadmap_swift)
check(len(titles) == 12, "Roadmap.swift defines 12 milestones")
roadmap_md = (ROOT / "Documentation/ROADMAP.md").read_text()
for num, title in titles:
    check(f"M{int(num):02d} — {title}" in roadmap_md, f"ROADMAP.md lists M{int(num):02d} {title}")
prompts = re.findall(r"\bM(\d{2})-P(\d{2})\b", roadmap_md)
check(len(set(prompts)) == 48, f"ROADMAP.md lists 48 distinct prompts (found {len(set(prompts))})")

print()
if errors:
    print(f"{len(errors)} check(s) failed")
    sys.exit(1)
print("All foundation checks passed")
