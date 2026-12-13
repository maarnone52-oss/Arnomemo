# M02-P01 Photo Import — Plan

> Native execution (owner said "Via"). Superpowers: TDD, independent review, verification (CI + screenshots).
> Follows the M02 readiness proposal (ARCHITECTURE): import lives in **Characters**; nothing is saved yet (storage = M02-P02).

**Goal:** Pick photos with the system picker (`PhotosPicker`, iPhone/iPad/Mac) or from files (`fileImporter`), read their format and size on the device, accept or reject them with clear reasons, and show the accepted ones — offline, no AI, no metadata sent anywhere.

## Architecture
- **Package — new module `ArnomemoPhotos`** (Foundation only; depends on Diagnostics, Domain): `PhotoFormat` (JPEG, HEIC, PNG), `PhotoCandidate` (bytes, type identifier, pixel size), `PhotoImportPolicy` (limits), `PhotoImportError: CodedError` (`PHO-001…005`). Linux-tested.
- **App — `Platform/PhotoMetadataReader`**: ImageIO (`CGImageSource`) reads type and pixel size without decoding the full image.
- **App — `Features/Characters/PhotoImportModel`** (`@Observable`, main actor), created by the App and passed through the environment (state above the shell, as recorded in M01-P04). Logs `photo.import_accepted` / `photo.import_rejected` with codes only — never image data, file names or locations.
- **UI** — Characters: imported photos first, then the buttons that add more (owner rule: controls below what they change); errors under the buttons; a line saying photos are not saved yet.

## Limits (policy)
JPEG/HEIC/HEIF/PNG only (RAW, WebP, GIF, TIFF, PDF deliberately refused) · ≤ 50 MB · each side ≥ 64 px · each side ≤ 12 000 px.

## Tests first
- Package: each limit and format; codes well-formed and unique (counts updated); module graph (7 → 8 modules).
- App: reader on a generated PNG (type + size), on garbage data (`PHO-005`); model with one good and one bad item → one accepted, one rejection with its code, log has no data.

## Carried into the M02-P02 plan (from the P01 review)
- Write each accepted photo to `Application Support/Photos` immediately; keep only id, file reference and thumbnail in memory (today all bytes stay in RAM).
- Decide explicitly whether to strip GPS/MakerNote when copying (`CGImageDestinationCopyImageSource` + `kCGImageMetadataShouldExcludeGPS`) and record it in ARCHITECTURE.
- Check file size with `resourceValues(.fileSizeKey)` before reading picked files.
- Duplicate detection; grouped rejection messages ("3 photos too small").
