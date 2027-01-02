# FarmFelo (ফার্মফেলো) — Android Installation Guide (APK)

## 1. Minimum Device Requirements

- **OS:** Android `7.0` (API `24`) or higher (targeted to Android `16` / API `36`)
- **Architecture:** `arm64-v8a`, `armeabi-v7a`, or `x86_64` (universal signed release APK)
- **Storage:** ~80–120 MB free space for app installation + local database/attachments
- **Internet:** **Not required** for installation or any core farm, animal, poultry, pet, clinical, finance, report, or offline knowledge-library operation.

---

## 2. Installing the Signed Release APK

1. Copy `releases\android\farmfelo-1.0.0-release.apk` to your Android phone or tablet (via USB cable, OTG drive, or local transfer).
2. Open your phone's **Files / My Files** app and tap `farmfelo-1.0.0-release.apk`.
3. If prompted by Android security:
   - Tap **Settings** → enable **Allow from this source** for your Files app.
   - Return and tap **Install**.
4. Once installed, open **ফার্মফেলো (FarmFelo)** from your app drawer (displays **ফার্মফেলো** when device language is Bangla, or **FarmFelo** in English).

---

## 3. Permissions Used & Privacy Guarantee

| Permission | Why It Is Requested | Optional? |
|---|---|---|
| `USE_BIOMETRIC` | Optional fingerprint/face unlock when local App PIN Lock is enabled | Yes |
| `POST_NOTIFICATIONS` | Local offline reminders for vaccinations, withdrawal periods, and farm tasks, and the quiet notification while local sync stays connected | Yes |
| `INTERNET` / `ACCESS_NETWORK_STATE` | Only used for updates and local sync. Each has its own switch and is off until you turn it on | Yes (100% offline capable) |

- `android:allowBackup="false"` and strict `data_extraction_rules.xml` are enforced so Android Auto Backup **never** silently uploads your private encrypted farm or veterinary database to cloud storage.

---

## 4. Installing via USB ADB (For Technicians / Developers)

```powershell
adb devices
adb install -r "D:\Projects\FarmFelo\releases\android\farmfelo-1.0.0-release.apk"
```
