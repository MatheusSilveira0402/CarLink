# carlink_ui

The fork's new Home screen, written in Flutter and embedded in the CarLink APK as an Android
archive (Flutter "add-to-app"). It draws Home only. CarPlay and Android Auto keep their native
screens, and every connection decision stays in `:carlink-core` (`SessionManager`).

- `lib/main.dart`: the Home layout. It is landscape, 1280×720 at 160 dpi (the K2401 head unit).
- `lib/session_bridge.dart`: the channels to `app/.../flutter/SessionBridge.kt`.
  - `carlink/session/state` (event channel): a stream of `{status, engine, phone, detail}`.
  - `carlink/session` (method channel): `primaryAction` and `openClassicHome`.
- `lib/theme.dart`: flat dark colours. There is no blur and no large gradient, because the
  PowerVR GE8300 is slow at both.

The app opens it as `FlutterHomeActivity`, a second launcher entry named "CarLink (new UI)". The
Compose Home stays the main entry until this screen replaces it.

## Build

The app depends on the archive this module builds, so build the archive first, and again after
every Dart change:

```powershell
cd carlink_ui
flutter test
flutter build aar --no-profile --no-debug --target-platform android-arm,android-x64
cd ..
.\gradlew.bat :app:assembleDebug
```

`android-arm` is the head unit (armeabi-v7a). `android-x64` is the emulator. An arm64-only device
has no Flutter library in this build, so the Flutter Home would not open there; the Compose Home
still works.
