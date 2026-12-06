import 'package:flutter/material.dart' hide ObjectKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agentic_starter/features/assistance/domain/models/assistance_state.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_screen.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/voice_command_button.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_mode_menu.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_agentic_starter/shared/i18n/generated/app_localizations.dart';

void main() {
  test(
    'reads every stable object from left to right and resumes with a fresh frame',
    () async {
      DetectedObject bottleAt(double left, HorizontalZone zone) =>
          DetectedObject(
            key: ObjectKey.bottle,
            label: 'Bottle',
            confidence: 0.9,
            boundingBox: BoundingBox(
              left: left,
              top: 0.1,
              width: 0.1,
              height: 0.2,
            ),
            zone: zone,
          );
      final left = bottleAt(0.1, HorizontalZone.left);
      final right = bottleAt(0.8, HorizontalZone.right);
      final center = bottleAt(0.4, HorizontalZone.center);
      final detector = FakeObjectDetector(cannedDetections: [right, left]);
      final coordinator = FakeSpeechCoordinator();
      final container = ProviderContainer(
        overrides: [
          objectDetectorProvider.overrideWithValue(detector),
          speechCoordinatorProvider.overrideWithValue(coordinator),
        ],
      );
      addTearDown(container.dispose);
      addTearDown(coordinator.dispose);
      final notifier = container.read(assistanceNotifierProvider.notifier);
      notifier.selectMode(AssistanceMode.objectRecognition);
      await notifier.processFrame(createFakeCameraFrame());
      expect(coordinator.spokenUtterances, [
        'Có 2 đồ vật. chai nước bên trái. chai nước bên phải.',
      ]);

      detector.cannedDetections = [left, right];
      await notifier.processFrame(createFakeCameraFrame());
      expect(coordinator.spokenUtterances, hasLength(1));

      detector.cannedDetections = [center, left];
      await notifier.processFrame(createFakeCameraFrame());
      expect(
        coordinator.spokenUtterances.last,
        'Có 2 đồ vật. chai nước bên trái. chai nước ở giữa.',
      );

      await notifier.pauseForMicrophone();
      await notifier.processFrame(createFakeCameraFrame());
      await notifier.resumeReading();
      expect(coordinator.spokenUtterances, hasLength(2));
      await notifier.processFrame(createFakeCameraFrame());
      expect(coordinator.spokenUtterances, hasLength(3));

      notifier.setTargetObject(ObjectKey.bottle);
      await notifier.processFrame(createFakeCameraFrame());
      expect(coordinator.spokenUtterances.last, 'chai nước ở giữa');
    },
  );

  testWidgets('stopping invalidates an OCR request before it can speak', (
    tester,
  ) async {
    final coordinator = FakeSpeechCoordinator();
    final reader = FakeTextReader(
      simulatedDelay: const Duration(milliseconds: 50),
    );
    final container = ProviderContainer(
      overrides: [
        speechCoordinatorProvider.overrideWithValue(coordinator),
        textReaderProvider.overrideWithValue(reader),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(coordinator.dispose);
    final notifier = container.read(assistanceNotifierProvider.notifier);
    notifier.selectMode(AssistanceMode.textReading);

    final frame = createFakeCameraFrame();
    final reading = notifier.captureAndReadText(() async => frame);
    await notifier.stopReading();
    await tester.pump(const Duration(milliseconds: 50));
    await reading;

    final state = container.read(assistanceNotifierProvider);
    expect(state.ocrResult, isNull);
    expect(state.isProcessing, isFalse);
    expect(coordinator.spokenUtterances, isEmpty);
    expect(frame.isReleased, isTrue);
  });

  testWidgets('switching modes drops an in-flight detection', (tester) async {
    final coordinator = FakeSpeechCoordinator();
    final detector = FakeObjectDetector(
      simulatedDelay: const Duration(milliseconds: 50),
      cannedDetections: const [
        DetectedObject(
          key: ObjectKey.bottle,
          label: 'Bottle',
          confidence: 0.88,
          boundingBox: BoundingBox(
            left: 0.1,
            top: 0.2,
            width: 0.2,
            height: 0.3,
          ),
          zone: HorizontalZone.left,
        ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        speechCoordinatorProvider.overrideWithValue(coordinator),
        objectDetectorProvider.overrideWithValue(detector),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(coordinator.dispose);
    final notifier = container.read(assistanceNotifierProvider.notifier);
    notifier.selectMode(AssistanceMode.objectRecognition);

    final frame = createFakeCameraFrame();
    final detection = notifier.processFrame(frame);
    notifier.selectMode(AssistanceMode.textReading);
    await tester.pump(const Duration(milliseconds: 50));
    await detection;

    final state = container.read(assistanceNotifierProvider);
    expect(state.mode, AssistanceMode.textReading);
    expect(state.detectedObjects, isEmpty);
    expect(coordinator.spokenUtterances, isEmpty);
    expect(frame.isReleased, isTrue);
  });

  Widget buildTestSubject({
    required FakeSpeechCoordinator coordinator,
    required FakeObjectDetector detector,
    required FakeTextReader reader,
    FakeVoiceCommandService? voice,
  }) {
    return ProviderScope(
      overrides: [
        speechCoordinatorProvider.overrideWithValue(coordinator),
        objectDetectorProvider.overrideWithValue(detector),
        textReaderProvider.overrideWithValue(reader),
        if (voice != null) voiceCommandProvider.overrideWithValue(voice),
      ],
      child: const MaterialApp(
        locale: Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AssistanceScreen(),
      ),
    );
  }

  testWidgets(
    'displays accessible mode buttons without a dedicated stop control',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final coordinator = FakeSpeechCoordinator();
      final detector = FakeObjectDetector();
      final reader = FakeTextReader();

      await tester.pumpWidget(
        buildTestSubject(
          coordinator: coordinator,
          detector: detector,
          reader: reader,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dừng đọc'), findsNothing);
      expect(find.text('Nhận diện đồ vật'), findsOneWidget);
      expect(find.text('Tìm đồ vật'), findsOneWidget);
      expect(find.text('Đọc văn bản'), findsOneWidget);
      expect(find.text('Nhận diện tiền'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    },
  );

  testWidgets(
    'banknote mode preserves back behavior without redundant controls',
    (tester) async {
      final coordinator = FakeSpeechCoordinator();
      final container = ProviderContainer(
        overrides: [speechCoordinatorProvider.overrideWithValue(coordinator)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AssistanceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Nhận diện tiền'));
      await tester.tap(find.text('Nhận diện tiền'));
      await tester.pumpAndSettle();
      expect(
        container.read(assistanceNotifierProvider).mode,
        AssistanceMode.banknoteRecognition,
      );
      expect(find.text('Nghe lại'), findsNothing);
      expect(find.text('Dừng đọc'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(
        container.read(assistanceNotifierProvider).mode,
        AssistanceMode.idle,
      );
      expect(find.text('Nhận diện tiền'), findsOneWidget);
      expect(coordinator.stopCallCount, greaterThan(0));
    },
  );

  testWidgets('target picker lists only the 16 v1 model classes', (
    tester,
  ) async {
    final coordinator = FakeSpeechCoordinator();
    final detector = FakeObjectDetector();
    final reader = FakeTextReader();

    await tester.pumpWidget(
      buildTestSubject(
        coordinator: coordinator,
        detector: detector,
        reader: reader,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tìm đồ vật'));
    await tester.pumpAndSettle();

    expect(find.text('Chọn đồ vật muốn tìm'), findsOneWidget);
    expect(find.text('chai nước'), findsOneWidget);
    expect(find.text('điện thoại'), findsOneWidget);
    final list = tester.widget<ListView>(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(ListView),
      ),
    );
    expect(list.childrenDelegate.estimatedChildCount, 16);
    expect(find.text('ví tiền'), findsNothing);
    expect(find.text('chìa khóa'), findsNothing);
    expect(find.text('bánh mì'), findsNothing);

    // Select chai nước
    await tester.tap(find.text('chai nước'));
    await tester.pumpAndSettle();

    expect(find.text('Đang tìm chai nước...'), findsOneWidget);
  });

  testWidgets('large text keeps modes reachable and microphone pinned', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final coordinator = FakeSpeechCoordinator();
    final voice = FakeVoiceCommandService();
    addTearDown(coordinator.dispose);
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      buildTestSubject(
        coordinator: coordinator,
        detector: FakeObjectDetector(),
        reader: FakeTextReader(),
        voice: voice,
      ),
    );
    await tester.pumpAndSettle();

    final mic = tester.getRect(find.byType(VoiceCommandButton));
    final settings = tester.getRect(find.byTooltip('Cài đặt'));
    expect(mic.width, greaterThanOrEqualTo(96));
    expect(settings.size, const Size(64, 64));
    expect(mic.top, greaterThan(settings.bottom));
    expect(tester.takeException(), isNull);

    final micBefore = tester.getRect(find.byType(VoiceCommandButton));
    final money = find.text('Nhận diện tiền');
    await tester.ensureVisible(money);
    expect(money.hitTestable(), findsOneWidget);
    expect(tester.getRect(find.byType(VoiceCommandButton)), micBefore);
    final read = find.text('Đọc văn bản');
    await tester.ensureVisible(read);
    await tester.tap(read);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(VoiceCommandButton)), micBefore);
    expect(find.text('Dừng đọc'), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(AssistanceModeMenu), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all four actions remain available after switching modes', (
    tester,
  ) async {
    final coordinator = FakeSpeechCoordinator();
    final voice = FakeVoiceCommandService();
    addTearDown(coordinator.dispose);
    addTearDown(voice.dispose);
    await tester.pumpWidget(
      buildTestSubject(
        coordinator: coordinator,
        detector: FakeObjectDetector(),
        reader: FakeTextReader(),
        voice: voice,
      ),
    );
    await tester.pumpAndSettle();
    final before = tester.getCenter(find.byType(VoiceCommandButton));
    await tester.tap(find.text('Đọc văn bản'));
    await tester.pumpAndSettle();
    for (final label in [
      'Nhận diện đồ vật',
      'Tìm đồ vật',
      'Đọc văn bản',
      'Nhận diện tiền',
    ]) {
      expect(find.text(label).hitTestable(), findsOneWidget);
    }
    expect(tester.getCenter(find.byType(VoiceCommandButton)), before);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'processes frame and displays detection results with relative position',
    (tester) async {
      final coordinator = FakeSpeechCoordinator();
      final detector = FakeObjectDetector(
        cannedDetections: [
          const DetectedObject(
            key: ObjectKey.bottle,
            label: 'Bottle',
            confidence: 0.88,
            boundingBox: BoundingBox(
              left: 0.1,
              top: 0.2,
              width: 0.2,
              height: 0.3,
            ),
            zone: HorizontalZone.left,
          ),
        ],
      );
      final reader = FakeTextReader();

      final container = ProviderContainer(
        overrides: [
          speechCoordinatorProvider.overrideWithValue(coordinator),
          objectDetectorProvider.overrideWithValue(detector),
          textReaderProvider.overrideWithValue(reader),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AssistanceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select recognition mode
      await tester.tap(find.text('Nhận diện đồ vật'));
      await tester.pump();

      // Process a test frame
      await container
          .read(assistanceNotifierProvider.notifier)
          .processFrame(createFakeCameraFrame());
      await tester.pumpAndSettle();

      expect(find.text('chai nước'), findsOneWidget);
      expect(find.text('Vị trí: bên trái'), findsOneWidget);
      expect(find.text('88%'), findsOneWidget);
    },
  );
}
