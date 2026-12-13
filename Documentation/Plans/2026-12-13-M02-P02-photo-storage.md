# M02-P02 Local Photo Storage — Plan

> Native execution (owner: "Si, no gps. Prosegui"). Superpowers: TDD, independent review, verification (CI + screenshots).

**Goal:** Accepted photos are saved on the device, survive app restarts, can be removed, and are stored **without GPS location** (owner decision, 2026-12-13).

## Architecture
- **Package (`ArnomemoPhotos`)**: `PhotoID`, `StoredPhoto` (id, format, upright size, bytes, date added, content hash), `NewPhoto`, `PhotoLibrary` contract (`add`, `all`, `data(for:)`, `delete`), `PhotoLibraryError: CodedError` (`PHL-001` not found, `002` storage unavailable, `003` corrupted, `004` duplicate). `InMemoryPhotoLibrary` + `PhotoLibraryContract` in TestSupport.
- **App `Platform/`**:
  - `PhotoSanitizer` (ImageIO): removes the GPS block. Lossless copy with `kCGImageMetadataShouldExcludeGPS` where ImageIO supports it; otherwise re-writes the image without the GPS dictionary.
  - `PhotoHasher` (CryptoKit SHA-256 of the saved bytes) for duplicate detection.
  - `FilePhotoLibrary` (actor): `Application Support/Photos/<id>.<ext>` + `index.json`; atomic writes; folder excluded from iCloud backup; base folder injectable for tests.
- **Model**: `PhotoImportModel` saves through the library, loads the saved photos (and thumbnails) at launch, deletes through the library; holds only ids, sizes and thumbnails in memory (no photo bytes). Picked files bigger than the limit are refused **before** being read.
- Logs: `photo.saved`, `photo.deleted`, `photo.library_loaded` (count), failures with codes only.

## Tests first
- Package: codes `PHL-001…004`; `StoredPhoto` Codable round trip; contract suite on the in-memory library (add/list/data/delete/duplicate/not found).
- App: sanitizer removes GPS from a JPEG and keeps the pixels' size; file library persists across instances, deletes files, rejects duplicates, excludes the folder from backup, reports not found; model saves, reloads after "restart", removes.
