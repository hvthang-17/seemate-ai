import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agentic_starter/core/permissions/permission_service.dart';
import 'package:flutter_agentic_starter/features/assistance/domain/models/assistance_state.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_camera_providers.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/voice_command_button.dart';
import 'package:flutter_agentic_starter/features/settings/presentation/assistance_preferences_provider.dart';
import 'package:flutter_agentic_starter/features/settings/presentation/settings_screen.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_agentic_starter/shared/i18n/generated/app_localizations.dart';

class _Granted implements PermissionService {
  @override
  Future<AppPermissionStatus> check(AppPermission permission) async =>
      AppPermissionStatus.granted;
  @override
  Future<AppPermissionStatus> request(AppPermission permission) =>
      check(permission);
  @override
  Future<bool> openSettings() async => true;
}

class _ControlledVoice extends FakeVoiceCommandService {
  final result = Completer<CommandResult>();
  Completer<bool>? availability;
  int starts = 0;
  int finishes = 0;
  int cancellations = 0;

  @override
  Future<bool> isOfflineAvailable() =>
      availability?.future ?? Future.value(true);

  @override
  Future<CommandResult> listenForCommand({
    Duration timeout = const Duration(seconds: 5),
    void Function()? onListening,
    bool targetOnly = false,
  }) {
    starts++;
    onListening?.call();
    return result.future;
  }

  @override
  Future<void> finishListening() async {
    finishes++;
    if (!result.isCompleted) result.complete(CommandResult.parse('đọc chữ'));
  }

  @override
  Future<void> stopListening() async {
    cancellations++;
    if (!result.isCompleted) {
      result.complete(
        const CommandResult(
          isUnderstood: false,
          isSupported: false,
          failure: VoiceCommandFailure.cancelled,
        ),
      );
    }
  }
}

void main() {
  Future<ProviderContainer> mount(
    WidgetTester tester,
    FakeVoiceCommandService voice, {
    bool accessible = false,
    bool expanded = false,
    ThemeData? theme,
    FakeAssistancePreferencesRepository? preferences,
  }) async {
    final container = ProviderContainer(
      overrides: [
        voiceCommandProvider.overrideWithValue(voice),
        cameraPermissionProvider.overrideWithValue(_Granted()),
        if (preferences != null)
          preferencesRepoProvider.overrideWithValue(preferences),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: theme,
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(accessibleNavigation: accessible),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 320,
                  height: 300,
                  child: VoiceCommandButton(overlay: true, expanded: expanded),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  for (final brightness in Brightness.values) {
    testWidgets('camera edge hold shows feedback in $brightness', (
      tester,
    ) async {
      final voice = _ControlledVoice();
      final theme = ThemeData(brightness: brightness);
      await mount(tester, voice, expanded: true, theme: theme);
      final button = find.byType(VoiceCommandButton);
      final surface = find.descendant(
        of: button,
        matching: find.byType(AnimatedContainer),
      );
      Color borderColor() {
        final decoration =
            tester.widget<AnimatedContainer>(surface).decoration
                as BoxDecoration;
        return (decoration.border! as Border).top.color;
      }

      final edge = tester.getTopLeft(button) + const Offset(12, 12);
      final gesture = await tester.startGesture(edge);
      await tester.pump(const Duration(milliseconds: 150));
      expect(borderColor(), theme.colorScheme.primary);
      expect(voice.starts, 0);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(borderColor(), theme.colorScheme.error);
      expect(voice.starts, 1);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(borderColor(), Colors.transparent);
      expect(voice.finishes, 1);
    });
  }

  testWidgets('hold records and release finishes once and dispatches result', (
    tester,
  ) async {
    final voice = _ControlledVoice();
    final container = await mount(tester, voice);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(VoiceCommandButton)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(voice.starts, 1);
    expect(voice.finishes, 0);
    expect(
      container.read(assistanceNotifierProvider).mode,
      AssistanceMode.idle,
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(voice.finishes, 1);
    expect(
      container.read(assistanceNotifierProvider).mode,
      AssistanceMode.textReading,
    );
  });

  testWidgets('release during preparation prevents late recording', (
    tester,
  ) async {
    final voice = _ControlledVoice()..availability = Completer<bool>();
    final container = await mount(tester, voice);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(VoiceCommandButton)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.up();
    await tester.pump();
    voice.availability!.complete(true);
    await tester.pumpAndSettle();
    expect(voice.starts, 0);
    expect(voice.finishes, 0);
    expect(voice.cancellations, 1);
    expect(
      container.read(assistanceNotifierProvider).mode,
      AssistanceMode.idle,
    );
  });

  testWidgets('accessible activation starts then finishes without holding', (
    tester,
  ) async {
    final voice = _ControlledVoice();
    final container = await mount(tester, voice, accessible: true);
    await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
    await tester.pump();
    expect(voice.starts, 1);
    expect(voice.finishes, 0);
    await tester.tap(find.byTooltip('Kết thúc nói lệnh'));
    await tester.pumpAndSettle();
    expect(voice.finishes, 1);
    expect(
      container.read(assistanceNotifierProvider).mode,
      AssistanceMode.textReading,
    );
  });

  testWidgets(
    'spoken appearance commands save and announce the selected appearance',
    (tester) async {
      final voice = FakeVoiceCommandService();
      final preferences = FakeAssistancePreferencesRepository();
      final container = await mount(
        tester,
        voice,
        accessible: true,
        preferences: preferences,
      );
      final speech =
          container.read(speechCoordinatorProvider) as FakeSpeechCoordinator;
      for (final (phrase, appearance, message) in [
        (
          'Chuyển sang giao diện sáng!',
          AssistanceAppearance.light,
          'Đã chuyển sang giao diện sáng.',
        ),
        (
          'Giao diện tối',
          AssistanceAppearance.dark,
          'Đã chuyển sang giao diện tối.',
        ),
        (
          'Đổi màu ứng dụng',
          AssistanceAppearance.light,
          'Đã chuyển sang giao diện sáng.',
        ),
      ]) {
        voice.enqueueResult(CommandResult.parse(phrase, targetOnly: true));
        await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
        await tester.pumpAndSettle();
        expect(preferences.current.appearance, appearance);
        expect(speech.spokenUtterances.last, message);
        expect(
          container.read(assistanceNotifierProvider).mode,
          AssistanceMode.idle,
        );
      }
    },
  );

  testWidgets(
    'spoken speed adjustment is applied and persisted for a new session',
    (tester) async {
      final voice = FakeVoiceCommandService();
      final preferences = FakeAssistancePreferencesRepository();
      final container = await mount(
        tester,
        voice,
        accessible: true,
        preferences: preferences,
      );
      voice.enqueueResult(CommandResult.parse('đọc nhanh hơn'));
      await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
      await tester.pumpAndSettle();

      expect(preferences.current.speechRate, 1.1);
      expect(
        (container.read(speechCoordinatorProvider) as FakeSpeechCoordinator)
            .speechRate,
        1.1,
      );
      expect(
        container.read(assistanceNotifierProvider).mode,
        AssistanceMode.idle,
      );
      final nextSession = ProviderContainer(
        overrides: [preferencesRepoProvider.overrideWithValue(preferences)],
      );
      addTearDown(nextSession.dispose);
      expect(
        (await nextSession.read(
          assistancePreferencesProvider.future,
        )).speechRate,
        1.1,
      );
    },
  );

  testWidgets(
    'spoken settings and back preserve the previous assistance mode',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final voice = FakeVoiceCommandService();
      final container = await mount(tester, voice, accessible: true);
      container
          .read(assistanceNotifierProvider.notifier)
          .selectMode(AssistanceMode.objectRecognition);
      await tester.pumpAndSettle();

      voice.enqueueResult(CommandResult.parse('cài đặt'));
      await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(
        container.read(assistanceNotifierProvider).mode,
        AssistanceMode.objectRecognition,
      );

      voice.enqueueResult(CommandResult.parse('quay lại'));
      await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsNothing);
      expect(
        container.read(assistanceNotifierProvider).mode,
        AssistanceMode.objectRecognition,
      );
      expect(container.read(assistanceNotifierProvider).feedbackPaused, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tap near preview edge pauses without starting recording', (
    tester,
  ) async {
    final voice = _ControlledVoice();
    final container = await mount(tester, voice, expanded: true);
    container
        .read(assistanceNotifierProvider.notifier)
        .selectMode(AssistanceMode.objectRecognition);
    await tester.pumpAndSettle();
    final bounds = tester.getRect(find.byType(VoiceCommandButton));
    expect(bounds.width, 320);
    expect(bounds.height, 300);
    await tester.tapAt(bounds.topLeft + const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(voice.starts, 0);
    expect(container.read(assistanceNotifierProvider).feedbackPaused, isTrue);
    await container.read(assistanceNotifierProvider.notifier).resumeReading();
    expect(container.read(assistanceNotifierProvider).feedbackPaused, isFalse);
  });

  testWidgets('hold far from icon still records across expanded hit target', (
    tester,
  ) async {
    final voice = _ControlledVoice();
    await mount(tester, voice, expanded: true);
    final bounds = tester.getRect(find.byType(VoiceCommandButton));
    final gesture = await tester.startGesture(
      bounds.topLeft + const Offset(12, 12),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(voice.starts, 1);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(voice.finishes, 1);
  });
}
