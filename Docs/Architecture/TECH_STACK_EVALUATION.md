# FarmFelo (ফার্মফেলো) — Technical Stack Evaluation & Selection

> **Host Toolchain Verified Locally:** Flutter `3.50.0` (stable, `enable-native-assets` active) • Dart `3.14.0` • Visual Studio 2022 `17.14.45` (Windows SDK `10.0.26100.0`) • Android SDK `36.1.0` • OpenJDK 21 LTS • Zero `flutter doctor` issues.

---

## 1. Application Framework — Flutter & Dart

| Criterion | Assessment |
|---|---|
| **Windows & Android Parity** | Single Dart codebase compiles to native Windows x64 C++ runner and Android ARM64/ARMv7 APK/AAB with identical Impeller/Skia rendering and HarfBuzz Bengali text shaping. |
| **Bangla Typography & Shaping** | Flutter's Skia/Impeller text engine uses native HarfBuzz OpenType shaping (`GSUB`/`GPOS`), guaranteeing accurate Bengali *matra*, *reph* (`র্ম`), *kar* (`া`, `ে`, `ো`), and complex conjuncts (`যুক্তাক্ষর`) using our bundled SIL OFL 1.1 fonts. |
| **Responsive & Accessibility** | Native `LayoutBuilder`, `MediaQuery`, `Semantics`, keyboard `Shortcuts`/`Actions` (`Ctrl+K`, `Escape`), high-DPI Windows scaling, and Android TalkBack/font-scaling support. |
| **Localization** | Official `flutter_localizations` + `intl` + ARB catalogs (`app_bn.arb` primary, `app_en.arb` mandatory) with zero runtime network fetch. |
| **Decision** | **SELECTED:** Flutter `3.50.x` / Dart `3.14.x`. |

---

## 2. State Management — Riverpod vs Bloc

| Criterion | **Riverpod (`flutter_riverpod` + `riverpod_annotation`)** | **Bloc (`flutter_bloc`)** |
|---|---|---|
| **Offline-First Stream Reactivity** | First-class `StreamProvider` directly binds Drift reactive SQL queries (`watchAllAnimals()`) to UI with automatic disposal and minimal boilerplate. | Requires manual stream subscriptions (`emit.forEach`) and verbose Event/State classes across 16 feature modules. |
| **Dependency Injection & Testing** | Built-in compile-safe DI (`ProviderScope(overrides: [...])`) makes unit/widget/integration mocking of DB, Crypto, and Clock effortless without needing `get_it`. | Needs separate DI container (`get_it` / `injectable`) alongside BlocProvider tree. |
| **Cross-Module Composition** | Derived providers cleanly compute dashboard KPIs, FCR, withdrawal warnings, and RBAC visibility reactively across the 7 Core Structures without circular dependencies. | Cross-Bloc synchronization requires stream listeners or mediator cubits. |
| **Decision** | **SELECTED: Riverpod (`flutter_riverpod` + `riverpod_generator`).** Cleaner DI, native reactive Drift integration, lower boilerplate across 16 modules, superior testability. | Rejected as primary (higher boilerplate for 16-module CRUD + reactive SQL queries). |

---

## 3. Navigation — GoRouter vs AutoRoute

| Criterion | **GoRouter (`go_router`)** | **AutoRoute (`auto_route`)** |
|---|---|---|
| **Official Support** | Maintained by the Flutter team (`flutter/packages`), BSD-3-Clause. | Community package (heavier codegen coupling). |
| **Adaptive Shell Support** | `StatefulShellRoute.indexedStack` preserves tab state cleanly across Android's 5 bottom tabs AND Windows' 15-item collapsible sidebar + contextual detail routes. | Strong typed routes, more ceremony when switching between desktop/mobile shell structures. |
| **RBAC Route Guards** | Clean synchronous `redirect` callback enforces App Lock, Onboarding completion, and Role permissions before rendering protected routes. | Route guards supported via middleware classes. |
| **Decision** | **SELECTED: `go_router`.** Official Flutter maintenance, stateful shells, clean RBAC redirects, zero extra route-generation fragility. | Rejected. |

---

## 4. Local Database & Encryption — Drift + `sqlite3` v3 Native Assets (`sqlite3mc`)

### Comparative Evaluation

| Option | Relational Integrity (FK/Checks) | FTS5 Offline Search | Cross-Platform Portable Backup | Encryption at Rest (Win + Android) | Decision |
|---|---|---|---|---|---|
| **Drift + `sqlite3` v3 (`sqlite3mc` Native Assets)** | Full SQLite relational power, compile-time type-safe SQL & Dart queries, explicit stepwise `MigrationStrategy` | Native SQLite **FTS5** built in (`-DSQLITE_ENABLE_FTS5`) | Single portable SQLite file via atomic `VACUUM INTO` | Built-in AES-256 / ChaCha20 via Dart Native Assets hook (`source: sqlite3mc`), **replaces obsolete `sqlcipher_flutter_libs`** | **SELECTED** |
| **Drift + `sqlcipher_flutter_libs`** | Same Drift power | Supported | Same | **`sqlcipher_flutter_libs` is officially EOL (`0.7.0+eol`) in `sqlite3` v3.x!** | **REJECTED (Obsolete)** |
| **sqflite / sqflite_sqlcipher** | Manual raw SQL strings, weak compile-time safety | Supported | Supported | Weak native Windows desktop support (requires separate `sqflite_common_ffi` hacks) | **REJECTED** |
| **Isar / ObjectBox** | NoSQL / weak relational FK & multi-table SQL joins for accounting/clinical audits | Custom indexing only | Non-standard binary formats, weaker cross-version archival inspection | Limited / paid commercial encryption tiers | **REJECTED** |

### Why `sqlite3mc` (SQLite3MultipleCiphers) via `sqlite3` v3 Native Assets Hooks
- Verified directly against Flutter `3.50.0` / Dart `3.14.0` (`enable-native-assets` enabled by default).
- Configures cleanly via `pubspec.yaml` `hooks.user_defines.sqlite3.source: sqlite3mc` (with SQLCipher v4 cipher profile compatibility: `PRAGMA cipher = 'sqlcipher'; PRAGMA legacy = 4;`), automatically bundling verified native binaries for **Windows x64** and **Android** with **FTS5 enabled** and zero manual `.dll`/`.so` copying!
- **License:** MIT / Public Domain / permissive open-source attribution cleanly displayed in FarmFelo's *About & Open-Source Licenses* screen.

---

## 5. Cryptography & Backup Packaging

| Layer | Candidate Options | Selected Choice & Rationale |
|---|---|---|
| **Password KDF (Backup & PIN)** | PBKDF2-HMAC-SHA256 vs **Argon2id** | **Argon2id** (`package:cryptography`, Apache 2.0) — memory-hard (resistant to GPU/ASIC brute-forcing); tuned cleanly for modest Android phones (`32 MiB` memory, `3` iterations, `2` parallelism, `32-byte` key) and run inside a background Dart `Isolate`. |
| **Authenticated Encryption** | AES-256-CBC+HMAC vs **AES-256-GCM** vs XChaCha20-Poly1305 | **AES-256-GCM** (`package:cryptography` / hardware-accelerated on modern ARMv8 & x64 CPUs) with **unique random 96-bit (12-byte) nonces** per encrypted archive/chunk and authenticated header AAD. *(Streaming chunked AEAD prevents OOM on large backups with media!)* |
| **Secure Key Storage** | Plaintext prefs vs **`flutter_secure_storage`** | **`flutter_secure_storage`** (BSD-3) — backed by **Android Keystore** and **Windows Credential Manager**. |
| **Archive & Checksums** | **`archive`** (ZIP) + **`crypto`** (SHA-256) | Pure Dart streaming ZIP packaging + SHA-256 per-file & archive verification before encryption/after decryption. |

---

## 6. Bengali PDF Generation & Export Engine (Critical Architectural Decision)

| Approach | Bengali OpenType Shaping (`ফার্মফেলো`, `খুরারোগ`, `স্বাস্থ্য`) | Offline Windows & Android | Selectable Unicode Text | Decision |
|---|---|---|---|---|
| **Raw `package:pdf` alone** | **BROKEN** — no HarfBuzz GSUB/GPOS shaping (detached *reph* and inverted *e-kar*) | Yes | Broken text | **REJECTED alone** |
| **`bangla_pdf_fixer` v3+ (`pdf_text_shaper` HarfBuzz FFI) + `pdf` + `printing`** | **GENUINE HarfBuzz OpenType shaping** using our exact bundled **Hind Siliguri** & **Noto Sans Bengali** SIL OFL 1.1 TTF fonts! (Requires Dart `^3.13`; main PC runs Dart `3.14.0`!) | Yes (Windows + Android native HarfBuzz bindings) | **Yes — crisp vector & selectable Unicode** | **SELECTED (Primary)** |
| **HTML-to-PDF via WebView** | Good shaping, but inconsistent across Android WebView versions and Windows WebView2 runtime dependencies | Requires external WebView2 runtime on Windows | Yes | **REJECTED as Primary** (kept only as documented contingency) |
| **Rasterized Widget-to-Image PDF** | Good visual look via Flutter Skia | Yes | **No** (flat image, huge file sizes, blurry zoom) | **REJECTED** |

### Supporting Export & Viewing Libraries
- **PDF Viewing (Knowledge Library & Report Previews):** **`pdfrx`** (MIT, PDFium-backed native rendering on both Windows & Android, offline text search inside PDFs!).
- **Spreadsheets (XLSX & CSV):** **`excel_plus`** (or active MIT `excel` fork supporting Dart 3.14) for `.xlsx` + **`csv`** (MIT) with UTF-8 BOM (`\uFEFF`) so Bangla columns open cleanly in Microsoft Excel on Windows without garbled text!
- **Native File Access:** **`file_picker`** (MIT) — Win32 Save/Open dialogs on Windows + Android SAF document picker streams on Android.

---

## 7. Secondary Capabilities

- **Charts:** **`fl_chart`** (MIT, pure Flutter Canvas, zero network, full Light/Dark theme token integration, supports touch tooltips & hover).
- **QR Codes:** **`qr_flutter`** (BSD-3, pure Flutter rendering for animal ear-tag QR cards) + **`mobile_scanner`** (BSD-3, Android camera scan; Windows falls back cleanly to manual ID/USB barcode scanner keyboard input).
- **Local Notifications:** **`flutter_local_notifications`** (BSD-3, supports Android channels + Windows native toast via `flutter_local_notifications_windows`).
- **Biometrics:** **`local_auth`** (BSD-3, supports Android Fingerprint/Face & Windows Hello, always backed by local PIN fallback).
- **Image Compression & Thumbnails:** **`image`** (MIT, pure Dart resize/JPEG-WebP compression inside background Isolate) + **`image_picker`** (Apache 2.0, Android camera/gallery; Windows delegates to `file_picker`).
- **Vector Brand Rendering:** **`flutter_svg`** (MIT) to render frozen Concept 06 SVGs directly from `Branding/Concepts/Concept-06/svg/`.
- **Portable IDs:** **`uuid`** (MIT) generating **UUIDv7** (time-ordered, globally unique across devices, B-tree index-friendly in SQLite!).
