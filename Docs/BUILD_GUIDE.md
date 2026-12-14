# FarmFelo (ফার্মফেলো) — Production Build Guide (Windows x64 & Android)

This guide covers reproducible release builds for **Windows x64** and **Signed Android APK** directly on the development machine.

---

## 1. Pre-Build Verification Checklist

Before generating release builds, run static analysis and the complete automated test suite:

```powershell
cd D:\Projects\FarmFelo\farmfelo_app
flutter pub get
flutter test --reporter expanded
```

Confirm all tests pass (`+16: All tests passed!`).

---

## 2. Building Windows x64 Release

```powershell
cd D:\Projects\FarmFelo\farmfelo_app
flutter build windows --release
```

### Build Output Location
`farmfelo_app\build\windows\x64\runner\Release\`

This directory contains `farmfelo.exe`, `flutter_windows.dll`, `sqlite3mc.dll`, `harfbuzz_ffi.dll`, plugin DLLs, and the complete `data\` folder (Flutter AOT assets, Concept 06 SVGs, and bundled SIL OFL 1.1 fonts).

### Creating the Portable Release Distribution Folder
Copy the entire `Release\` directory to `D:\Projects\FarmFelo\releases\windows\FarmFelo-1.0.0-win64\` along with the distribution README. **All DLLs and the `data\` folder must remain in the same folder as `farmfelo.exe`.**

---

## 3. Configuring Local Android Release Signing (Outside Source Control)

Never commit signing keystores or passwords into the repository.

1. Generate a 4096-bit RSA PKCS12 keystore outside the project directory (for example, `%USERPROFILE%\.farmfelo-keys\farmfelo-release.jks`):
   ```powershell
   New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.farmfelo-keys"
   keytool -genkeypair -v -keystore "$env:USERPROFILE\.farmfelo-keys\farmfelo-release.jks" `
     -storetype PKCS12 -keyalg RSA -keysize 4096 -validity 10000 -alias farmfelo_release
   ```
2. Create gitignored `farmfelo_app\android\key.properties`:
   ```properties
   storePassword=<YOUR_KEYSTORE_PASSWORD>
   keyPassword=<YOUR_KEY_PASSWORD>
   keyAlias=farmfelo_release
   storeFile=C:/Users/<USERNAME>/.farmfelo-keys/farmfelo-release.jks
   ```
3. Confirm `farmfelo_app\.gitignore` contains `/android/key.properties` and `*.jks`.

---

## 4. Building Signed Android Release APK

```powershell
cd D:\Projects\FarmFelo\farmfelo_app
flutter build apk --release
```

### Output Artifact
- Gradle output: `farmfelo_app\build\app\outputs\flutter-apk\app-release.apk`
- Packaged handover copy: `D:\Projects\FarmFelo\releases\android\farmfelo-1.0.0-release.apk`

### Verifying the Signed Release APK

```powershell
& "$env:ANDROID_HOME\build-tools\36.1.0\apksigner.bat" verify --verbose --print-certs `
  "D:\Projects\FarmFelo\releases\android\farmfelo-1.0.0-release.apk"

& "$env:ANDROID_HOME\build-tools\36.1.0\aapt2.exe" dump badging `
  "D:\Projects\FarmFelo\releases\android\farmfelo-1.0.0-release.apk" | Select-String "package:|sdkVersion:|targetSdkVersion:|application-label"
```

Optional Play Store App Bundle (`AAB`) can also be built with:
```powershell
flutter build appbundle --release
```
