# HealthFolio Android Release Runbook

Public branding is **Focal Labs** / **HealthFolio**. Keep Asianol and Asian Oil Private Limited out of Play listing copy, screenshots, and in-app strings. Assistant consent copy should keep the existing “outside AI provider” wording.

This Android app is the Expo / React Native client in `apps/mobile`. The live iPhone app remains the native SwiftUI surface. Android is generated with Expo Continuous Native Generation; do not commit `apps/mobile/android/`, keystores, or `google-services.json`.

## Release identity

| Field | Value |
|---|---|
| App name | HealthFolio |
| Android package | `com.focallabs.healthfolio` (`androidPackage` in `apps/mobile/release-identity.json`) |
| Version | `1.0.0` (`versionCode` 1) |
| URL scheme | `healthfolio` |
| Auth callback | `healthfolio://auth/callback` |
| Expo project | `@starklabs/healthfolio` |
| EAS project ID | `b06f1d7e-8692-4995-9a4f-8641dbffadbf` |

Confirm the package name before the first Play Console upload. Android package names cannot be changed later.

## Local verification (no EAS cloud build)

The Expo account is on the free plan. Prefer local checks:

```bash
cd apps/mobile
npm run typecheck
npm run lint
npm test
npx expo config --type public
npx expo prebuild --platform android --no-install
```

If the Android SDK and JDK 17+ are installed:

```bash
cd apps/mobile/android
./gradlew :app:assembleDebug
```

## EAS profiles

Do not start a remote EAS build unless the owner asks and the monthly quota allows it.

| Profile | Android output | Use |
|---|---|---|
| `development` | debug APK + dev client | Local native debugging |
| `preview` | APK, internal distribution | Group testers |
| `production` | AAB | Play Console |

```bash
# Only after the owner approves a paid/quota build:
cd apps/mobile
npx eas-cli@19 build --platform android --profile preview
npx eas-cli@19 build --platform android --profile production
```

## Owner setup outside this repo

1. **Confirm package name** `com.focallabs.healthfolio` or change `androidPackage` before the first Play upload.
2. **Google Play Console**: create the HealthFolio listing under Focal Labs, complete Data safety, content rating, and privacy policy (`https://starklabs2026-crypto.github.io/health-tracker/privacy/`).
3. **Play App Signing**: after the first AAB upload, copy the app-signing SHA-1 (and upload-key SHA-1).
4. **Google Cloud OAuth**:
   - Keep the existing Web client ID used by Supabase (`googleWebClientId`).
   - Create an **Android** OAuth client for `com.focallabs.healthfolio`.
   - Add every SHA-1: EAS upload keystore, Play App Signing, and local debug if testers use debug APKs.
   - Native Google Sign-In on Android does **not** need Firebase. Add `google-services.json` only if the owner later chooses the Firebase plugin path.
5. **EAS credentials**: let EAS generate the Android upload keystore on the first Android build. Download and store it privately. Never commit `*.jks` / `*.keystore`.
6. **Supabase Auth**:
   - Redirect URLs already include `healthfolio://auth/callback` for iOS; confirm the same URL is allowed for Android email, magic-link, recovery, and OAuth callbacks.
   - Google provider stays enabled with the Web client ID / secret.
   - Apple Sign-In stays iOS-only in the Android UI.
7. **Tester distribution**: share the `preview` APK with group testers, or use Play internal testing after the first AAB.
8. **SHA-1 collection after the first signed build**:

```bash
# From a downloaded APK / installed tester build:
npx @react-native-google-signin/config-doctor

# Or from EAS:
cd apps/mobile
npx eas-cli@19 credentials --platform android
```

Google Sign-In `DEVELOPER_ERROR` on Android almost always means the package name or SHA-1 is missing from the Android OAuth client.
