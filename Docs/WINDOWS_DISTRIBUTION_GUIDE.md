# FarmFelo (ফার্মফেলো) — Windows x64 Distribution & Usage Guide

## 1. System Requirements

- **OS:** Windows 10 (64-bit, version 1809+) or Windows 11 (64-bit)
- **RAM:** 4 GB minimum (8 GB recommended)
- **Disk Space:** ~120 MB for the portable application folder + local database/attachments
- **Runtime:** Microsoft Visual C++ Redistributable 2015–2022 x64 (present on modern Windows 10/11 installations)
- **Internet:** **Not required** — runs 100% offline.

---

## 2. Portable Distribution Package

The complete self-contained Windows release is packaged at:

`D:\Projects\FarmFelo\releases\windows\FarmFelo-1.0.0-win64\`

### Required Folder Contents (Keep Together!)

```text
FarmFelo-1.0.0-win64/
├── farmfelo.exe                         # Main Windows x64 Release executable (Concept 06 icon)
├── flutter_windows.dll                  # Flutter Desktop Engine
├── sqlite3mc.dll                        # SQLite3MultipleCiphers AES-256 + FTS5 + WAL native engine
├── harfbuzz_ffi.dll                     # HarfBuzz native Bengali OpenType PDF shaping library
├── *.dll                                # Native plugin DLLs (printing, secure storage, local auth, notifications)
├── data/                                # Flutter AOT snapshot, Concept 06 SVGs & SIL OFL 1.1 fonts
└── README.txt                           # Quick-start instructions
```

> **Important:** Do **not** copy `farmfelo.exe` alone to the Desktop without its accompanying `.dll` files and `data/` folder. To put a shortcut on the Desktop, right-click `farmfelo.exe` → **Send to → Desktop (create shortcut)** (or **Create shortcut**).

---

## 3. Running & Local Data Location

1. Double-click `farmfelo.exe` inside `FarmFelo-1.0.0-win64\`.
2. On first launch, choose **বাংলা** or **English**, create your local profile & first farm (or optionally tick **Load Sample Bangladesh Data**), and optionally set a local App Lock PIN.
3. Your encrypted SQLite database and private attachments are stored automatically in your Windows user profile under:
   `%APPDATA%\FarmFelo\FarmFelo\FarmFeloData\`
4. Your 256-bit SQLite master key is stored securely in **Windows Credential Manager (DPAPI)** — never in plaintext next to the database.
5. Before moving to a new PC or reinstalling Windows, create a password-protected **`.farmfelo`** backup via **ব্যাকআপ ও তথ্য (Data & Backup)** and copy it to external media.
