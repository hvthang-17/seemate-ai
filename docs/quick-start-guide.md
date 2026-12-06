# Quick start

## Run the app

CI uses Flutter **3.47.1**. Use the same version locally to match its Android
toolchain checks; upgrade Flutter and the Android build tools together.

Run these commands from the repository root with Flutter installed and an
Android emulator or physical device connected:

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -t lib/main.dart
```

| Configuration | Entry point |
| --- | --- |
| Development | [lib/main.dart](../lib/main.dart) |
| Staging | [lib/main_staging.dart](../lib/main_staging.dart) |
| Production | [lib/main_production.dart](../lib/main_production.dart) |

Each entry point selects `ConfigurationProfile.current` before calling
`initializeFlutterApp`. The app opens the SeeMate AI assistance screen.
Use the [Android evaluation build](evaluation/text_speech/n3-03-voice-commands.md)
to bundle the Zipformer and EfficientDet models for device testing.

For the integrated online demo, follow the [Render Free and HTTPS APK guide](evaluation/online/render-free-deployment.md). It covers the backend, separate HTTPS manifest and the build command.

On the first Android launch, the usage guide can read itself with an installed
offline Vietnamese voice. With accessibility navigation active, use the guide's
Listen button to start speech. Closing the guide stores a local flag. Open
**Settings → Usage guide** to read or hear it again.

On Windows, check the Java version reported by `flutter doctor -v`. If
Flutter selects Android Studio's Java 25, point Flutter at an installed
JDK 21 before running the app. Gradle 8.14.3 supports JDK 21.

```powershell
flutter config --jdk-dir "C:\Program Files\Java\jdk-21.0.11"
flutter doctor -v
flutter run -d 4b3fef9a
```

Use the path to your JDK 21 installation and the device ID from
`flutter devices`. The JDK setting applies to Flutter on this machine.

## Build a feature

Create the narrowest useful vertical slice:

1. Domain model
2. Repository contract
3. Use case
4. Data source and repository implementation
5. Riverpod provider/notifier in `presentation/<feature>_providers.dart`
6. `ConsumerWidget` screen and GoRouter route
7. Provider-state and widget tests

GetIt/Injectable composes use cases, repositories, and infrastructure. A
Riverpod provider bridges a dependency into presentation; Riverpod creates and
owns the notifier. Annotate dependency classes where appropriate, then
regenerate Injectable registrations. Do not register feature notifiers in
GetIt or pass them into screen constructors from routes.

See [assistance providers](../lib/features/assistance/presentation/assistance_providers.dart)
for typed state and replaceable adapter dependencies. Choose provider lifetime
explicitly and register cleanup for owned resources with `ref.onDispose`.
Shared GetIt services retain their own lifecycle ownership.

## Connect providers and routing

[App initialization](../lib/app.dart) calls `configureDependencies()` before
mounting the app with a `ProviderScope` and Android adapter overrides. Tests
can override adapter providers with fakes.

[GoRouter](../lib/core/router/router.dart) constructs the screen; the screen
reads its providers under the root `ProviderScope`:

```dart
GoRoute(
  path: '/',
  builder: (_, _) => const FirstUseGuide(child: AssistanceScreen()),
)
```

Keep navigation, dialogs, and snackbars in widgets. See
[Code standards](code-standards.md) for state and disposal rules and
[System architecture](system-architecture.md) for the current dependency flow
and the separately labeled camera/AI target design.

## Generate and verify

```sh
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

Run focused reference tests when changing this flow:

```sh
flutter test test/features/assistance/assistance_screen_test.dart test/widget_test.dart
```

[Assistance tests](../test/features/assistance/assistance_screen_test.dart) use
provider overrides and fakes. [The widget test](../test/widget_test.dart) verifies
the routed assistance screen.

Regenerate from source annotations/ARB files when needed; never manually edit
generated Injectable, Freezed, JSON, or localization output.
