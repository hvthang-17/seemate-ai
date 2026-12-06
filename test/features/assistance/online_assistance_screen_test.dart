import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_agentic_starter/core/camera/camera_session_controller.dart';
import 'package:flutter_agentic_starter/core/permissions/permission_service.dart';
import 'package:flutter_agentic_starter/features/assistance/domain/models/assistance_state.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_camera_providers.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_screen.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/voice_command_button.dart';
import 'package:flutter_agentic_starter/features/online_detection/data/online_image_capture.dart';
import 'package:flutter_agentic_starter/features/online_detection/domain/online_detection.dart';
import 'package:flutter_agentic_starter/features/online_detection/presentation/online_detection_provider.dart';
import 'package:flutter_agentic_starter/features/online_detection/presentation/online_policy.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart'
    hide ObjectKey;
import 'package:flutter_agentic_starter/shared/i18n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Permissions implements PermissionService {
  @override
  Future<AppPermissionStatus> check(AppPermission permission) async =>
      AppPermissionStatus.granted;
  @override
  Future<AppPermissionStatus> request(AppPermission permission) =>
      check(permission);
  @override
  Future<bool> openSettings() async => true;
}

class _Wifi implements OnlineNetworkMonitor {
  @override
  Future<OnlineNetwork> current() async => OnlineNetwork.wifi;
  @override
  Stream<OnlineNetwork> get changes => const Stream.empty();
}

class _Call {
  _Call(this.request, this.frame, this.cancelled);
  final OnlineRequest request;
  final CapturedJpeg frame;
  final Future<void> cancelled;
  final result = Completer<OnlineResult>();
}

class _Repository implements OnlineDetectionRepository {
  final calls = <_Call>[];
  @override
  Future<OnlineResult> detect(
    OnlineRequest request,
    CapturedJpeg image, {
    required Future<void> cancelled,
    required void Function() onSent,
  }) {
    final call = _Call(request, image, cancelled);
    calls.add(call);
    onSent();
    return call.result.future;
  }
}

class _Voice extends FakeVoiceCommandService {
  String next = '';
  bool targeted = false;

  @override
  Future<CommandResult> listenForCommand({
    Duration timeout = const Duration(seconds: 5),
    void Function()? onListening,
    bool targetOnly = false,
  }) async {
    targeted = targetOnly;
    onListening?.call();
    return CommandResult.parse(next, targetOnly: targetOnly);
  }
}

const _result = (
  status: OnlineStatus.recognized,
  objects: [(name: 'chìa khóa', position: OnlinePosition.left)],
);

void main() {
  late _Repository repository;
  late FakeSpeechCoordinator speech;
  late FakeAssistancePreferencesRepository prefs;
  late ProviderContainer container;
  var captures = 0;

  Future<void> mount(
    WidgetTester tester, {
    _Voice? voice,
    bool consent = true,
    bool compact = false,
  }) async {
    captures = 0;
    repository = _Repository();
    speech = FakeSpeechCoordinator();
    prefs = FakeAssistancePreferencesRepository(
      initialPreferences: AssistancePreferences(onlineEnabled: consent),
    );
    container = ProviderContainer(
      overrides: [
        cameraDriverProvider.overrideWithValue(FakeCameraDriverAdapter()),
        cameraPermissionProvider.overrideWithValue(_Permissions()),
        cameraDetectionEnabledProvider.overrideWithValue(true),
        onlineDetectionRepositoryProvider.overrideWithValue(repository),
        onlineNetworkMonitorProvider.overrideWithValue(_Wifi()),
        preferencesRepoProvider.overrideWithValue(prefs),
        speechCoordinatorProvider.overrideWithValue(speech),
        voiceCommandProvider.overrideWithValue(voice),
        onlineJpegCaptureProvider.overrideWith(
          (_, camera) => ({required bool Function() isCurrent}) async {
            if (!isCurrent()) return null;
            expect(camera.status, CameraSessionStatus.previewing);
            return (
              bytes: Uint8List.fromList([255, 216, ++captures]),
              timestamp: DateTime.utc(2026, 12, 6, 0, 0, captures),
            );
          },
        ),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(speech.dispose);
    if (compact) {
      await tester.binding.setSurfaceSize(const Size(320, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              accessibleNavigation: voice != null,
              textScaler: TextScaler.linear(compact ? 1.8 : 1),
            ),
            child: child!,
          ),
          home: const AssistanceScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> say(WidgetTester tester, _Voice voice, String phrase) async {
    voice.next = phrase;
    await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
    await tester.pumpAndSettle();
  }

  testWidgets('camera stays tall and fixed when switching modes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await mount(tester, voice: _Voice());
    final viewport = find.byKey(const ValueKey('assistance-camera-viewport'));
    final initial = tester.getRect(viewport);
    expect(initial.width, 358);
    expect(initial.height, greaterThan(450));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Nhận diện đồ vật'));
    await tester.pumpAndSettle();
    expect(tester.getRect(viewport), initial);
    final headingTop = tester.getTopLeft(find.text('Chế độ: Nhận diện đồ vật'));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Nhận diện tiền'));
    await tester.pumpAndSettle();
    expect(tester.getRect(viewport), initial);
    expect(tester.getTopLeft(find.text('Chế độ: Nhận diện tiền')), headingTop);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Đọc văn bản'));
    await tester.pumpAndSettle();
    expect(tester.getRect(viewport), initial);
    expect(tester.getTopLeft(find.text('Chế độ: Đọc văn bản')), headingTop);
    expect(find.byIcon(Icons.document_scanner).hitTestable(), findsOneWidget);
  });

  testWidgets(
    'touch online is accessible on small screens and deduplicates busy taps',
    (tester) async {
      final semantics = tester.ensureSemantics();

      await mount(tester, compact: true);
      final button = find.widgetWithText(OutlinedButton, 'Phân tích online');
      final recognize = find.widgetWithText(OutlinedButton, 'Nhận diện đồ vật');
      final banknotes = find.widgetWithText(OutlinedButton, 'Nhận diện tiền');
      expect(
        tester.getTopLeft(banknotes).dy,
        greaterThan(tester.getTopLeft(recognize).dy),
      );
      expect(
        tester.getTopLeft(button).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(banknotes).dy),
      );
      await tester.ensureVisible(button);
      final micBefore = tester.getCenter(find.byType(VoiceCommandButton));
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('Phân tích online'), findsWidgets);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.byType(VoiceCommandButton)), micBefore);
      expect(find.text('Chế độ: Phân tích online'), findsOneWidget);
      expect(repository.calls, hasLength(1));
      expect(container.read(onlineDetectionProvider).isBusy, isTrue);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(repository.calls, hasLength(1));
      repository.calls.single.result.complete(_result);
      await tester.pumpAndSettle();
      expect(
        speech.spokenUtterances.last,
        'Trong ảnh vừa chụp: chìa khóa ở bên trái.',
      );
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets(
    'consent dialog focuses cancel and approval never starts a request',
    (tester) async {
      await mount(tester, consent: false);
      final button = find.widgetWithText(OutlinedButton, 'Phân tích online');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Hủy'))
            .autofocus,
        isTrue,
      );
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(prefs.current.onlineEnabled, isFalse);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đồng ý'));
      await tester.pumpAndSettle();
      expect(prefs.current.onlineEnabled, isTrue);
      expect(captures, 0);
      expect(repository.calls, isEmpty);
    },
  );

  testWidgets('touch search accepts a typed target and routes online', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.text('Tìm đồ vật'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhập tên vật cần tìm'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'chìa khóa');
    await tester.tap(find.widgetWithText(TextButton, 'Tìm đồ vật'));
    await tester.pumpAndSettle();
    expect(repository.calls.single.request.target, 'chìa khóa');
    repository.calls.single.result.complete(_result);
    await tester.pumpAndSettle();
  });

  testWidgets(
    'voice follow-up routes locally or online, and resume takes a fresh frame',
    (tester) async {
      final voice = _Voice();
      await mount(tester, voice: voice);
      await say(tester, voice, 'Tìm vật');
      await say(tester, voice, 'chai nước');
      expect(voice.targeted, isTrue);
      expect(
        container.read(assistanceNotifierProvider).mode,
        AssistanceMode.targetSearch,
      );
      expect(repository.calls, isEmpty);
      await say(tester, voice, 'Tìm vật');
      await say(tester, voice, 'chìa khóa');
      expect(voice.targeted, isTrue);
      final first = repository.calls.single;
      expect(first.request.target, 'chìa khóa');
      await tester.tapAt(
        tester.getCenter(find.byType(VoiceCommandButton)) + const Offset(45, 0),
      );
      await tester.pumpAndSettle();
      await first.cancelled;
      first.result.complete(_result);
      await tester.pumpAndSettle();
      expect(
        speech.spokenUtterances.any((s) => s.startsWith('Trong ảnh vừa chụp:')),
        isFalse,
      );
      expect(repository.calls, hasLength(1));
      await say(tester, voice, 'Tiếp tục đọc');
      final second = repository.calls.last;
      expect(repository.calls, hasLength(2));
      expect(second.request.target, first.request.target);
      expect(second.frame.timestamp.isAfter(first.frame.timestamp), isTrue);
      second.result.complete(_result);
      await tester.pumpAndSettle();
      await say(tester, voice, 'Nghe lại');
      expect(repository.calls, hasLength(2));
      expect(
        speech.spokenUtterances.last,
        'Hãy yêu cầu lại để kiểm tra ảnh mới.',
      );
      await say(tester, voice, 'Phân tích online');
      expect(repository.calls.last.request.task, OnlineTask.analyze);
      repository.calls.last.result.complete(_result);
      await tester.pumpAndSettle();
    },
  );
}
