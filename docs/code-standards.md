# Code standards

## Feature layout

Use the layers a feature needs. Small features can keep files directly in
each layer. Shared assistance contracts live in `lib/shared/assistance_contracts/`.

```text
lib/features/<feature>/
├── data/
│   ├── repositories/
│   └── sources/
├── domain/
│   ├── models/
│   ├── repositories/
│   └── use_cases/
└── presentation/
    ├── <feature>_screen.dart
    └── <feature>_providers.dart
```

Dependencies point inward: presentation uses domain; data implements domain.
Infrastructure shared by features belongs in `lib/core/`.

## Riverpod 2

Use providers/notifiers for feature state. GetIt/Injectable composes use cases,
repositories, and infrastructure; Riverpod creates and owns notifiers. The
reference implementation is [AssistanceNotifier](../lib/features/assistance/presentation/assistance_providers.dart).
It owns typed assistance state and reads replaceable adapter providers.

Rules:

- Expose immutable state through a provider; update `state` inside its notifier.
- Use `AsyncValue<T>` for loading/data/error when appropriate.
- Derive reactive values in providers using `ref.watch` rather than duplicate
  mutable state. Use `ref.read` for user-triggered notifier actions.
- Keep ephemeral widget-only interaction state local to a `StatefulWidget`.
- Ignore duplicate load actions while loading unless concurrency is intentional.
- Keep Flutter navigation, dialogs, and snackbars at the widget boundary.
- Choose lifetime explicitly. For a new auto-disposed feature,
  use the matching Riverpod 2 auto-dispose provider/notifier types and plan
  request cancellation and cleanup; route creation alone does not define scope.

## Widgets and rebuilds

Use `ConsumerWidget` for a screen that watches feature state, or a focused
`Consumer` for a smaller subtree. See [AssistanceScreen](../lib/features/assistance/presentation/assistance_screen.dart) for watching state and dispatching notifier actions.

Render initial, loading, data, and error states explicitly. When using pattern
matching, handle `AsyncData` and `AsyncError` before `AsyncLoading`, with
a final `AsyncValue` fallback. Define refresh behavior deliberately so existing
data or errors are not accidentally hidden.

One-shot actions such as navigation, dialogs, and snackbars remain widget
responsibilities. Prefer handling the result of a user action; use widget-level
`ref.listen` when a state transition must trigger a one-shot UI action. Any
explicitly owned subscription must be closed by its owner.

## Disposal

Every object that creates a timer, stream subscription, controller, or
`WidgetsBindingObserver` must release it. Use `ref.onDispose` for
provider-owned resources and widget/service `dispose` for resources owned
there. A provider that borrows a GetIt singleton must not dispose that shared
service when a screen closes. Handle cancellation or late results when an
async operation can outlive its owner.

Do not introduce a base view-model class solely for disposal. Add `dispose`
only to the concrete owner that needs it.

## Data and errors

- Match the failure type to the operation. The camera, detector, OCR and
  banknote APIs use `Either` with `CameraSessionFailure`, `DetectionFailure`,
  `OcrFailure` and `BanknoteFailure` respectively. Voice commands report
  `VoiceCommandFailure` through `CommandResult`.
- The [online repository](../lib/features/online_detection/data/dio_online_detection_repository.dart)
  maps transport and response errors to `OnlineDetectionException`. The
  notifier exposes `OnlineFailure` in `OnlineState`. Keep image uploads
  separate from the starter HTTP logging, cache and offline queue.
- Use cases express domain operations.
- For `AsyncValue` state, map failures into `AsyncError(error, stackTrace)` and
  successful results into `AsyncData`. Multi-stage flows such as assistance
  and online detection also use typed state with explicit failure fields.
- UI renders a localized generic message and never raw exceptions.
- Parse raw JSON only at data boundaries.

## Dependency injection

For dependencies composed through GetIt, annotate implementations or use
the registration module, then regenerate Injectable registrations. Android
assistance adapters also use provider overrides in the bootstrap. Choose
lifetimes explicitly.
Bridge these dependencies into Riverpod with focused providers. Keep GetIt lookups in composition/provider boundaries;
notifiers read those providers, and tests override them with fakes.

The root [bootstrap](../lib/app.dart) configures GetIt before mounting
`ProviderScope(child: App())`. The [router](../lib/core/router/router.dart)
builds the assistance screen; it does not resolve or pass a notifier. Do not
register a second notifier instance in GetIt. Plain provider/notifier
declarations do not require build runner; DI/Freezed/JSON annotation changes do.
Never edit generated files by hand.

## UI and localization

Use Material 3, `SafeArea`, lazy list/grid builders, accessible semantics, and
width-adaptive layouts. Route production text through ARB resources for every
supported locale.

Include Vietnamese TalkBack labels and non-visual feedback as required by the
[PRD](../tasks/prd-seemate-ai.md). Keep Stop reading reachable through the
camera viewport tap and the microphone's TalkBack action. Validate these
flows on physical Android devices.

## Testing

Use small fakes. Test notifier state transitions with `ProviderContainer` and
dependency overrides, then the user-visible flow under `ProviderScope` with
the same overrides. Dispose test containers. Existing examples:
[assistance tests](../test/features/assistance/assistance_screen_test.dart) and
[router/widget test](../test/widget_test.dart). Test cleanup and reconnection
behavior for long-lived services.

Required baseline:

```sh
flutter analyze
flutter test
```

The commands above are the baseline for app-code changes. Documentation-only
changes require source/example and link checks. See the
[quick start](quick-start-guide.md) for generation and focused test commands.
