<h1 align="center">
    Data4Diabetes App- Reference implementation
</h1>
<h2>
    For digital wallet, privacy dashboard and solid pod based decentralised applications.
</h2>

<p align="center">
    <a href="/../../commits/" title="Last Commit"><img src="https://img.shields.io/github/last-commit/decentralised-dataexchange/data4diabetes-app?style=flat"></a>
    <a href="/../../issues" title="Open Issues"><img src="https://img.shields.io/github/issues/decentralised-dataexchange/data4diabetes-app?style=flat"></a>
    <a href="./LICENSE" title="License"><img src="https://img.shields.io/badge/License-Apache%202.0-green.svg?style=flat"></a>
</p>


<p align="center">
  <a href="#about">About</a> •
  <a href="#getting-started">Getting started</a> •
  <a href="#developer-options">Developer Options</a> •
  <a href="#release-status">Release status</a> •
  <a href="#contributing">Contributing</a> •
  <a href="#licensing">Licensing</a>
</p>

## About

This repository contains a reference implementation of a diabetes application integrated with digital wallet agents and solid pods. This is part of Swedish Innovation Agency Vinnova funded project [Data4Diabetes - Swedish Health Data Space pilot with diabetes data using a MyData Operator infrastructure](https://www.vinnova.se/p/data4diabetes---swedish-health-data-space-pilot-with-diabetes-data-using-a-mydata-operator-infrastructure/). 

The app is written in Flutter and is released towards android and iOS and will be used as reference app towards demonstrating digital wallet, privacy dashboard and solid pod integrations to any third party app within a health dataspace. 

## Getting started

### Requirements

| | Version |
|---|---|
| Flutter | 3.47 or later |
| Android | Android Studio, JDK 17, minimum Android 9 (API 28), target API 36 |
| iOS | Xcode with CocoaPods, minimum iOS 16.6, a device (the simulator is not supported) |
| Data Wallet SDK | 2026.12.3 on Android, 2026.12.2 on iOS |

The Data Wallet SDKs are private. Ask an L3-iGrant organisation owner for read access to `data-wallet-sdk-android`, `android-stack-view`, `qr-code-scanner-android` and `data-wallet-sdk-ios`.

### Privacy Dashboard API key

The app reads the Privacy Dashboard API key from the build, not from the code. Ask an iGrant.io administrator for the key, then create `privacy_dashboard.json` in the project root:

```
{"PRIVACY_DASHBOARD_API_KEY": "<your key>"}
```

The file is ignored by git. Pass it to every run and build with `--dart-define-from-file=privacy_dashboard.json`, as in the commands below. Without it, registration, data agreements and other Privacy Dashboard calls fail.

### Android

The Android SDK is downloaded from GitHub Packages, which needs a personal access token.

1. On GitHub, open Settings > Developer settings > Personal access tokens > Tokens (classic) and generate a token with only the `read:packages` scope. Fine-grained tokens do not work with GitHub Packages for Maven. If the organisation uses SSO, authorise the token for L3-iGrant.
2. Create `android/github.properties`:
   ```
   gpr.usr=<your GitHub username>
   gpr.key=<your token>
   ```
   The file is ignored by git. On a build server, set the `GPR_USER` and `GPR_API_KEY` environment variables instead.
3. For wallet unit attestation with Play Integrity, create `android/wallet.properties` with the Google Cloud project number of the app:
   ```
   wua.cloudProjectNumber=<project number>
   ```
   The file is ignored by git. On a build server, set the `WUA_CLOUD_PROJECT_NUMBER` environment variable instead. Without it, the wallet requests attestation without a Play Integrity token. Developer Options can override the number.
4. Run the app:
   ```
   flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=privacy_dashboard.json
   ```

### iOS

The iOS SDK is a Swift package that Xcode downloads from GitHub with your saved GitHub login.

1. If this Mac has no GitHub login with access to the SDK, create a fine-grained token for L3-iGrant with access to `data-wallet-sdk-ios` only and the Contents: Read-only permission. Save it in the keychain by cloning the repository once and entering the token as the password:
   ```
   git clone https://github.com/L3-iGrant/data-wallet-sdk-ios /tmp/sdk-check && rm -rf /tmp/sdk-check
   ```
2. Sign in to Xcode with an Apple ID that is a member of the development team, and turn on Developer Mode on the iPhone.
3. Run the app:
   ```
   FLUTTER_XCODE_SWIFT_ENABLE_EXPLICIT_MODULES=NO flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=privacy_dashboard.json
   ```
   The variable works around a missing dependency in Privacy Dashboard iOS ([privacy-dashboard-ios#27](https://github.com/L3-iGrant/privacy-dashboard-ios/issues/27)).

### Builds

| Flavour | Entry point |
|---|---|
| dev | `lib/main_dev.dart` |
| prod | `lib/main_prod.dart` |

For the Play Store, build an app bundle:

```
flutter build appbundle --flavor prod -t lib/main_prod.dart --dart-define-from-file=privacy_dashboard.json
```

Every native library in the bundle is 16 KB aligned, as Google Play requires. Release signing reads `android/key.properties` (`storeFile`, `keyAlias`, `storePassword`, `keyPassword`), which is ignored by git.

For the App Store, build the archive with Flutter rather than archiving in Xcode, so that the key and the build setting are applied:

```
FLUTTER_XCODE_SWIFT_ENABLE_EXPLICIT_MODULES=NO flutter build ipa --flavor prod -t lib/main_prod.dart --dart-define-from-file=privacy_dashboard.json
```

Then open `build/ios/archive/Runner.xcarchive` in Xcode and upload it from the Organizer with Distribute App.

### Sign-in redirect

When an issuer asks the user to sign in, the issuer returns the user to the app on `data4diabetes-wallet://callback`, on both Android and iOS. Issuers that allow-list redirect URIs must allow this one.

## Developer Options

Tap the version in Settings five times to open Developer Options. The settings are kept across app starts and logout.

| Setting | Default |
|---|---|
| Trust check | Enforce |
| Signed issuer metadata | Prefer |
| Batch issuance | On, with key attestation |
| Wallet unit attestation | On, staging wallet provider |
| Wallet screens | Bottom sheet |

Developer Options can also open, back up and delete the wallet, check the wallet status with the wallet provider, and reset the settings to their defaults.

## Release status 

First release done (15-Nov-2023). All subsequent releases can be found [here](https://github.com/decentralised-dataexchange/data4diabetes-app/releases).

## Contributing

Feel free to improve the app and send us a pull request. If you found any problems, please create an issue in this repo.

## Licensing
Copyright (c) 2026 iGrant Technologies AB (iGrant.io), Sweden

Licensed under the Apache License, Version 2.0 (the "License"); you may not use this file except in compliance with the License.

You may obtain a copy of the License at https://www.apache.org/licenses/LICENSE-2.0.


