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
# Logs must stay on the device: no log shipping or file-based log export.
forbidden += [r"\bOSLogStore\b", r"\bMetricKit\b", r"\bMXMetricManager\b"]
# No web content, remote push, or on-device/remote AI-ML frameworks.
forbidden += [r"\bimport\s+WebKit\b", r"\bWKWebView\b", r"\bimport\s+SafariServices\b",
              r"\bregisterForRemoteNotifications\b", r"\bimport\s+NaturalLanguage\b",
              r"\bimport\s+Speech\b", r"\bimport\s+CreateML\b", r"\bimport\s+FoundationModels\b"]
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

# 6. Module boundaries in Packages/ArnomemoKit (M00-P02).
PKG = ROOT / "Packages/ArnomemoKit"
D = "ArnomemoDiagnostics"
allowed = {
    "ArnomemoDiagnostics": set(),
    "ArnomemoDomain": {D},
    "ArnomemoPersistence": {D, "ArnomemoDomain"},
    "ArnomemoScheduling": {D, "ArnomemoDomain", "ArnomemoPersistence"},
    "ArnomemoTemplates": {D, "ArnomemoDomain"},
    "ArnomemoCharacters": {D, "ArnomemoDomain"},
    "ArnomemoAnimation": {D, "ArnomemoDomain", "ArnomemoTemplates"},
    "ArnomemoTestSupport": {D, "ArnomemoDomain", "ArnomemoPersistence", "ArnomemoScheduling",
                            "ArnomemoTemplates", "ArnomemoCharacters", "ArnomemoAnimation"},
}
# Any attributes (@testable, @preconcurrency, @_exported…), access level and
# import kind (`import struct X.Y`) are allowed before the module name.
IMPORT_RE = (r"^\s*(?:@\w+(?:\([^)]*\))?\s+)*"
             r"(?:(?:public|package|internal|fileprivate|private)\s+)?"
             r"import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?(\w+)")
check((PKG / "Package.swift").is_file(), "Packages/ArnomemoKit/Package.swift exists")
package_text = (PKG / "Package.swift").read_text()
check(".package(" not in package_text, "ArnomemoKit has no external package dependencies")
for module, deps in allowed.items():
    src = PKG / "Sources" / module
    check(src.is_dir(), f"module {module} exists")
    for f in src.rglob("*.swift"):
        imports = set(re.findall(IMPORT_RE, f.read_text(), flags=re.M))
        bad = imports - {"Foundation"} - deps
        check(not bad, f"{f.relative_to(ROOT)} imports only Foundation + allowed modules" + (f" -> {sorted(bad)}" if bad else ""))
# Package.swift graph == allowed map == each module's ModuleDescriptor.
declared = {name: set(re.findall(r'"(\w+)"', deps or ""))
            for name, deps in re.findall(r'\.target\(\s*name:\s*"(\w+)"(?:,\s*dependencies:\s*\[([^\]]*)\])?',
                                         package_text)}
check(declared == allowed, "Package.swift dependencies match the allowed map")
for module, deps in allowed.items():
    if module == "ArnomemoTestSupport":
        continue
    text = "".join(f.read_text() for f in (PKG / "Sources" / module).rglob("*.swift"))
    m = re.search(r'ModuleDescriptor\(name:\s*"(\w+)",\s*dependencies:\s*\[([^\]]*)\]\)', text)
    described = (("Arnomemo" + m.group(1)), {"Arnomemo" + d for d in re.findall(r'"(\w+)"', m.group(2))}) if m else None
    check(described == (module, deps), f"{module} ModuleDescriptor matches Package.swift")
pbx_text = pbx
check("relativePath = Packages/ArnomemoKit;" in pbx_text, "app links the local ArnomemoKit package")
check("productName = ArnomemoTestSupport;" not in pbx_text, "test doubles are not linked into the app")

# 7. Localization (M01-P01): English source, complete Italian translation.
def swift_string(path, name):
    m = re.search(name + r'\s*=\s*"([^"]+)"', (ROOT / path).read_text(encoding="utf-8"))
    return m.group(1) if m else ""
OFFLINE_SUMMARY = swift_string("Core/OfflinePolicy.swift", r"static let summary")
APP_SUBTITLE = swift_string("Core/AppInfo.swift", r"static let appSubtitle")
PLATFORM_NAMES = re.findall(r'return "([^"]+)"', (ROOT / "Platform/PlatformInfo.swift").read_text(encoding="utf-8"))
catalog_path = ROOT / "Resources/Localizable.xcstrings"
check(catalog_path.is_file(), "Resources/Localizable.xcstrings exists")
if catalog_path.is_file():
    catalog = json.loads(catalog_path.read_text(encoding="utf-8"))
    check(catalog.get("sourceLanguage") == "en", "string catalog source language is English")
    strings = catalog.get("strings", {})
    check(len(strings) > 0, f"string catalog has entries ({len(strings)})")
    missing = [k for k, v in strings.items()
               if (v.get("localizations", {}).get("it", {}).get("stringUnit", {}).get("state") != "translated"
                   or not v["localizations"]["it"]["stringUnit"].get("value", "").strip())]
    check(not missing, "every string has a translated Italian value" + (f" -> missing {missing}" if missing else ""))
    # Literal UI text in Swift must be in the catalog (CI never writes keys back).
    literal_re = re.compile(
        r'(?:\b(?:Text|Label|LocalizedStringKey|SectionLabel|InlineError|Button|Toggle|ArnoChip)\s*\(\s*'
        r'|\b(?:label|title|subtitle|caption|accessibilityLabel):\s*)"((?:[^"\\]|\\.)+)"')
    # Plain string arrays used as keys, e.g. `let animations: [LocalizedStringKey] = ["Wave", …]`.
    key_array_re = re.compile(r'\[LocalizedStringKey\]\s*=\s*\[([^\]]*)\]')
    ui_files = [f for d in ("App", "Features") for f in (ROOT / d).rglob("*.swift")]
    def code_only(text):
        return "\n".join(line.split("//", 1)[0] for line in text.splitlines())
    used = set()
    for f in ui_files:
        code = code_only(f.read_text(encoding="utf-8"))
        used |= set(literal_re.findall(code))
        for group in key_array_re.findall(code):
            used |= set(re.findall(r'"([^"]+)"', group))
    used |= {OFFLINE_SUMMARY, APP_SUBTITLE} | set(PLATFORM_NAMES)
    not_in_catalog = sorted(k for k in used if k not in strings and "\\(" not in k)
    check(not not_in_catalog, f"all {len(used)} UI strings are in the catalog" + (f" -> missing {not_in_catalog}" if not_in_catalog else ""))
    roadmap_titles = [t for _, t in titles]
    absent = [t for t in roadmap_titles if t not in strings]
    check(not absent, "every milestone title is in the catalog" + (f" -> {absent}" if absent else ""))

print()
if errors:
    print(f"{len(errors)} check(s) failed")
    sys.exit(1)
print("All foundation checks passed")
