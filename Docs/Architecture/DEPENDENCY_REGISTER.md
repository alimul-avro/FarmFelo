# FarmFelo (ফার্মফেলো) — Verified Dependency Register & License Compliance

> **Compatibility Baseline:** Flutter `3.50.0` (stable) • Dart `3.14.0` • Windows `x64` • Android `API 24+` (Compile SDK `36`)  
> **Network Policy:** Zero core package introduces hidden cloud dependencies or mandatory telemetry. Exact minor versions will be resolved & locked via `flutter pub get` during Stage 4 Phase 1 initialization.

---

## 1. Production Dependency Evaluation Table

| Dependency | Purpose | Windows | Android | License | Offline? | Maintenance & Known Constraints | Decision |
|---|---|---|---|---|---|---|---|
| `flutter_riverpod` + `riverpod_annotation` | Reactive state management & compile-safe DI | Yes | Yes | MIT | Yes | Actively maintained; zero reflection; uses `riverpod_generator` in dev | **Adopt** |
| `go_router` | Declarative adaptive routing, stateful shells & RBAC redirects | Yes | Yes | BSD-3-Clause | Yes | Official Flutter team package | **Adopt** |
| `drift` + `drift_dev` | Type-safe SQLite ORM, DAOs, reactive streams, migrations, FTS5 | Yes | Yes | MIT | Yes | Gold-standard offline Flutter SQL library | **Adopt** |
| `sqlite3` (v3.x + Native Assets `sqlite3mc`) | Native SQLite engine with encryption (SQLite3MultipleCiphers) & FTS5 | Yes (`x64`) | Yes (`arm64`/`v7a`) | MIT / Public Domain | Yes | Replaces obsolete `sqlcipher_flutter_libs` (`0.7.0+eol`); requires Dart Native Assets (enabled in Flutter 3.50) | **Adopt** |
| `cryptography` | Argon2id KDF + AES-256-GCM AEAD backup encryption | Yes | Yes | Apache-2.0 | Yes | Pure Dart + native acceleration; run KDF/bulk crypto in `Isolate.run` | **Adopt** |
| `crypto` | SHA-256 file, attachment & manifest integrity checksums | Yes | Yes | BSD-3-Clause | Yes | Official Dart team package | **Adopt** |
| `flutter_secure_storage` | OS-protected secret storage (DB key wrap, PIN salt) | Yes (CredMan) | Yes (Keystore) | BSD-3-Clause | Yes | Store only small secrets/keys, never bulk data | **Adopt** |
| `local_auth` | Optional biometric unlock (Windows Hello / Android Biometrics) | Yes | Yes | BSD-3-Clause | Yes | Official Flutter team package; always pair with local PIN fallback | **Adopt** |
| `file_picker` | Native Windows Save/Open dialogs & Android SAF document picker | Yes | Yes | MIT | Yes | Use stream/byte APIs on Android SAF; never hardcode `/sdcard/` paths | **Adopt** |
| `path_provider` + `path` | Platform-safe app-private storage & logical path joining | Yes | Yes | BSD-3-Clause | Yes | Official Flutter/Dart team packages | **Adopt** |
| `archive` | Portable ZIP packaging/extraction inside `.farmfelo` envelope | Yes | Yes | Apache-2.0 | Yes | Supports streaming file I/O for large attachments | **Adopt** |
| `pdf` + `bangla_pdf_fixer` (v3+) | Offline PDF generation with genuine HarfBuzz Bengali OpenType shaping | Yes | Yes | Apache-2.0 / BSD-3 | Yes | `bangla_pdf_fixer` v3 uses HarfBuzz (`pdf_text_shaper`), requires Dart `^3.13`, supports bundled `Noto Sans Bengali` & `Hind Siliguri` | **Adopt (Verify in Phase 1 Spike)** |
| `printing` | Cross-platform print preview, OS print dialog & PDF sharing | Yes | Yes | Apache-2.0 | Yes | Native Windows & Android print pipelines | **Adopt** |
| `pdfrx` | Offline veterinary reference PDF viewer & report previewer | Yes (PDFium) | Yes (PDFium) | MIT | Yes | Built-in text search & zoom; requires Windows Developer Mode for symlinks during dev build | **Adopt** |
| `csv` | RFC-4180 CSV export/import (UTF-8 with BOM for Excel Bangla support) | Yes | Yes | MIT | Yes | Pure Dart, zero native overhead | **Adopt** |
| `excel` / `excel_plus` | Multi-sheet `.xlsx` export for financial, batch & inventory reports | Yes | Yes | MIT | Yes | Verify active Dart 3.14-compatible fork at Stage 4 Phase 1; run large exports in `Isolate` | **Adopt** |
| `fl_chart` | Production, growth, FCR & financial charts | Yes | Yes | MIT | Yes | Pure Flutter Canvas; full Concept 06 Light/Dark token styling | **Adopt** |
| `flutter_svg` | Rendering frozen Concept 06 vector brand marks & monoline icons | Yes | Yes | MIT | Yes | Official Flutter community/team supported | **Adopt** |
| `qr_flutter` | Rendering animal ear-tag QR cards | Yes | Yes | BSD-3-Clause | Yes | Pure Flutter Canvas, zero network | **Adopt** |
| `mobile_scanner` | Android camera QR scanning for fast animal lookup | No (graceful fallback) | Yes | BSD-3-Clause | Yes | Guarded behind `Platform.isAndroid`; Windows uses text/USB HID scanner input | **Adopt (Android-only)** |
| `flutter_local_notifications` + `timezone` | Offline vaccine, withdrawal, follow-up & task reminders | Yes | Yes | BSD-3-Clause | Yes | Uses `flutter_local_notifications_windows` on desktop & Android channels on mobile | **Adopt** |
| `image` | Local image resizing, thumbnailing & compression | Yes | Yes | MIT | Yes | Pure Dart; run in `Isolate.run` to avoid UI jank | **Adopt** |
| `image_picker` | Android camera capture for animal/attachment photos | Via `file_picker` | Yes | Apache-2.0 | Yes | Official Flutter team package | **Adopt (Android)** |
| `uuid` | Portable RFC-9562 **UUIDv7** primary keys | Yes | Yes | MIT | Yes | Time-ordered globally unique IDs across Windows & Android | **Adopt** |
| `intl` + `flutter_localizations` | Bilingual `bn-BD` / `en-US` ARB catalogs & date formatting | Yes | Yes | BSD-3-Clause | Yes | Official Flutter SDK | **Adopt** |
| `dio` | Explicit user-initiated downloads of permitted reference packs ONLY | Yes | Yes | MIT | **Online-Only (Optional)** | Strictly isolated inside Core 6 `KnowledgeUpdateClient` with timeout, cancellation & SHA-256 verification | **Adopt (Isolated to Core 6)** |
| `connectivity_plus` | Non-blocking network availability status indicator | Yes | Yes | BSD-3-Clause | Yes | Never blocks offline features; informs optional update checks only | **Adopt** |

### Explicitly Rejected Packages
- **`sqlcipher_flutter_libs`**: Officially EOL (`0.7.0+eol`) with `sqlite3` v3.x — replaced by `sqlite3` Native Assets hooks.
- **`syncfusion_flutter_*`**: Proprietary/restrictive commercial community license thresholds — avoided to keep FarmFelo 100% permissive open-source license clean.
- **`hive` / `isar`**: Lacks relational FK constraints, SQLite FTS5, and standardized portable archival guarantees.
- **Any Firebase / Supabase / Mandatory Cloud SDK**: Violates offline-first local data ownership principle.

---

## 2. Commercial Attribution & License Compliance Checklist (Mandatory in Stage 4)

All adopted libraries use permissive commercial-friendly licenses (**MIT**, **BSD-3-Clause**, **Apache-2.0**, **SIL OFL 1.1**, **Public Domain**). Stage 4 Settings → **About FarmFelo → Open-Source Licenses** MUST register and display:
1. Flutter & Dart SDK BSD notices (`showLicensePage` / custom branded Concept 06 license view).
2. **SIL Open Font License 1.1 (`OFL.txt`)** for all 5 bundled font families (`Hind Siliguri`, `Noto Sans Bengali`, `Manrope`, `Inter`, `IBM Plex Mono`) sourced from `Branding/Fonts/`.
3. **SQLite3MultipleCiphers / SQLCipher** copyright & license notice per Community Edition redistribution rules.
4. **HarfBuzz (`bangla_pdf_fixer`)** and **Apache-2.0** (`cryptography`, `archive`, `pdf`, `printing`) notices.

---

## 3. Stage 4 Implementation Lock & Engineering Adjustments (2026-11-22)

Verified via `flutter pub get` (`Dart 3.14.0` / `Flutter 3.50.0`) and full release builds:

- **`sqlite3 3.9.1` (`hooks.user_defines.sqlite3.source: sqlite3mc`):** Confirmed active on Windows x64 and Android with `PRAGMA cipher='sqlcipher'; PRAGMA legacy=4;`, WAL mode, FTS5 Bangla, and raw-disk ciphertext verification.
- **Pure-Dart OOXML `.xlsx` Writer (`lib/core/export/xlsx_writer.dart`) replacing `excel ^4.0.6`:** `excel ^4.0.6` pins `xml <7.0.0` and `archive ^3.6.1`, conflicting with `bangla_pdf_fixer ^3.1.0` (`pdf ^3.13.0` → `xml ^7.0.1`). Replaced cleanly with a zero-dependency-conflict standards-compliant OOXML writer built on `archive ^4.7.1` + `xml ^7.0.1`.
- **`printing ^5.14.2` (`5.15.1` `PdfPreview`) replacing `pdfrx 1.3.5`:** `pdfrx 1.3.5` failed Dart `3.14.0` compilation on `PdfFileCache?` dereference in `pdf_file_cache.dart`. Replaced cleanly with `printing`'s native offline `PdfPreview` widget across Windows and Android.
- **`flutter_local_notifications ^23.0.0` (`23.0.3` + `timezone 0.11.2`):** Upgraded from `^19.1.0` to align with `xml ^7.0.1`.
