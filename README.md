# Centsy

## Build a signed Android APK

Create a release keystore and keep it backed up:

```powershell
keytool -genkey -v -keystore android/app/centsy-release.jks -keyalg RSA -keysize 3072 -validity 10000 -alias centsy
```

Create `android/key.properties` with the keystore credentials:

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=centsy
storeFile=app/centsy-release.jks
```

Build the APK with `flutter build apk --release`. The project version is set in
`pubspec.yaml`; the APK is written to
`build/app/outputs/flutter-apk/app-release.apk`.

Never commit `android/key.properties` or the keystore. Keep a secure backup:
the same key is required to sign future updates.
