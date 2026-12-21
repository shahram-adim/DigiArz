# DigiArz Android Release Signing Preparation

This repository currently builds a **Debug APK signed with Android's debug key** for CI testing. It does not yet produce a store-ready signed Release APK or Android App Bundle (AAB).

## Confirmed application identity

- Application name: DigiArz
- Android application ID: `com.digiarz.app`
- Current package version: `1.0.0`
- Capacitor: `6.2.1`
- Java: `17`

## Required owner-managed GitHub Actions secrets

Before enabling a signed release workflow, the repository owner must create a permanent Android upload/release keystore locally and add these repository secrets under **Settings → Secrets and variables → Actions**:

| Secret name | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded contents of the JKS/PKCS12 keystore |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Alias selected when creating the key |
| `ANDROID_KEY_PASSWORD` | Key password |

Never commit the keystore, passwords, or signing material to the repository, issues, pull requests, or chat. Keep a secure offline backup of the keystore and its passwords. Losing the signing key can prevent updates to an already-published app.

## Generate a keystore locally

Run this on a trusted computer with Java's `keytool` installed. Choose and securely store your own passwords; do not reuse example passwords.

```bash
keytool -genkeypair -v \
  -keystore digiarz-release.jks \
  -alias digiarz \
  -keyalg RSA -keysize 2048 -validity 10000
```

Encode the keystore for the GitHub secret:

- macOS/Linux: `base64 -w 0 digiarz-release.jks` (on macOS, use `base64 < digiarz-release.jks | tr -d '\\n'`)
- PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("digiarz-release.jks"))`

Paste the resulting single-line value into `ANDROID_KEYSTORE_BASE64`. Add the other three values as separate secrets. Do not send these values to anyone.

## Release workflow requirements

The repository now includes an opt-in manually-triggered `build-signed-release` job in `.github/workflows/android-apk.yml`. After adding all four secrets, open Actions → DigiArz Android APK → Run workflow and set `build_signed_release` to true. The job:

1. Require all four secrets and fail closed if any are missing.
2. Decode the keystore only into the ephemeral GitHub Actions runner.
3. Configure the Android `release` signing config without printing secrets.
4. Build both `assembleRelease` (APK) and `bundleRelease` (AAB).
5. Verify the APK/AAB signature and record SHA-256 checksums.
6. Upload artifacts only; do not create a GitHub Release or publish to an app store automatically.

## Current status and boundary

- Debug APK workflow: present.
- Signed Release APK/AAB workflow: implemented on the PR branch; not yet executed.
- Signing secrets: not inspected or created.
- No production, authentication, database, order-engine, or deployment changes are part of this preparation.
- Do not enable release signing until the repository owner has created and safely backed up the keystore and configured the four secrets.
