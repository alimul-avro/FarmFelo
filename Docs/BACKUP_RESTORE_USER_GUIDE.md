# FarmFelo (ফার্মফেলো) — ব্যাকআপ ও নিরাপদ রিস্টোর ব্যবহার নির্দেশিকা
# Backup & Safe Restore User Guide (`.farmfelo`)

FarmFelo is **100% offline-first** and never forces your farm, financial, or veterinary records onto any third-party cloud server. Instead, you own portable, strongly encrypted **`.farmfelo`** backup files that move seamlessly between **Windows PCs** and **Android phones/tablets**.

---

## 1. নিরাপত্তা ও এনক্রিপশন (Security Architecture)

Every `.farmfelo` backup archive uses:
- **Key Derivation:** Argon2id (`32 MiB` RAM, `3` iterations, `2` lanes, unique random salt per backup)
- **Cipher:** Chunked `1 MiB` **AES-256-GCM** authenticated encryption with unique derived 96-bit nonces and authenticated header metadata (AAD)
- **Integrity Verification:** `checksums.json` storing exact **SHA-256** hashes of the portable SQLite snapshot and every bundled photo/PDF attachment
- **Cross-Platform Portability:** Backups never embed your Windows DPAPI or Android Keystore key — restoring onto a new phone or PC automatically re-encrypts the restored database with that new device's own secure keystore key.

---

## 2. ব্যাকআপ তৈরি করার নিয়ম (Creating a `.farmfelo` Backup)

1. Open **ব্যাকআপ ও তথ্য (Data & Backup)** from the left sidebar (Windows) or **আরও → ব্যাকআপ ও তথ্য (More → Backup & Restore)** on Android.
2. Click **ব্যাকআপ তৈরি করুন (Create `.farmfelo` Backup)**.
3. Enter and confirm a strong password (minimum 6 characters; recommended 10+ characters).
   > **গুরুত্বপূর্ণ সতর্কতা (Important):** FarmFelo cannot recover a forgotten backup password. Store it securely offline.
4. Choose where to save the `.farmfelo` file (USB flash drive, external hard disk, Documents folder, or Android Downloads/SD card).
5. Wait for the confirmation message showing the saved file path. The backup is also logged in **সাম্প্রতিক ব্যাকআপ ইতিহাস (Backup History)**.

---

## 3. অন্য ডিভাইসে স্থানান্তর (Moving Between Windows & Android)

Transfer the `.farmfelo` file using any offline or personal method you trust:
- USB cable between Android phone and Windows PC
- USB OTG flash drive / SD card
- Local Wi-Fi transfer or private email/Drive copy (the file itself remains fully AES-256-GCM encrypted in transit)

---

## 4. নিরাপদ রিস্টোর করার নিয়ম (Safe Restore — Replace vs. Merge)

1. Open **ব্যাকআপ ও তথ্য (Data & Backup)** on the destination Windows PC or Android device.
2. Click **রিস্টোর করুন (Restore Backup)** and select your `.farmfelo` file.
3. Inspect the **Non-PII Backup Preview** (source platform, schema version, farm/animal/batch/visit counts).
4. Choose your restore strategy:
   - **নিরাপদ মার্জ (`Safe Merge / UUIDv7`):** Adds missing records from the backup while preserving existing local records. On clinical conflicts, **veterinarian-authored records (`vet_authored`) strictly take precedence** and can never be overwritten by `owner_reported` entries.
   - **সম্পূর্ণ প্রতিস্থাপন (`Replace All`):** Replaces the destination database with the verified backup contents, re-encrypted with the destination device's keystore key.
5. Enter your backup password and click **রিস্টোর শুরু করুন (Run Verified Restore)**.

### স্বয়ংক্রিয় রোলব্যাক সুরক্ষা (Automatic Rollback Safety)
Before modifying a single live row, FarmFelo automatically captures a **pre-restore encrypted rollback snapshot** (`rollback_snapshots/pre_restore_<timestamp>.sqlite`). If the password is wrong, any byte was tampered with, a file checksum fails, or power/execution is interrupted mid-restore, FarmFelo automatically rolls back to the pre-restore snapshot so your live farm data stays intact.
