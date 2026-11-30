import 'dart:async';

import 'package:flutter_agentic_starter/features/banknote_recognition/domain/banknote_recognition.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/presentation/banknote_evaluation_provider.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_agentic_starter/main_banknote_evaluation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const note = BanknoteDetection(
  denomination: BanknoteDenomination.vnd50000,
  confidence: 0.9,
  boundingBox: BoundingBox(left: 0.1, top: 0.2, width: 0.7, height: 0.5),
);

class FakeRecognizer implements BanknoteRecognizerContract {
  List<BanknoteDetection> detections = [note];
  Completer<Either<BanknoteFailure, List<BanknoteDetection>>>? delayed;
  @override
  Future<Either<BanknoteFailure, List<BanknoteDetection>>> recognize(
    CameraFrame frame,
  ) async => delayed == null ? Right(detections) : delayed!.future;
  @override
  void dispose() {}
}

void main() {
  late FakeRecognizer recognizer;
  late FakeSpeechCoordinator speech;
  late ProviderContainer container;
  late BanknoteEvaluationNotifier notifier;
  late ProviderSubscription<AsyncValue<BanknoteRecognition>> subscription;
  final time = DateTime(2026);
  Future<void> frame(int index) => notifier.process(
    createFakeCameraFrame(
      id: 'f$index',
      timestamp: time.add(Duration(milliseconds: index * 400)),
    ),
    (r) => r.status == BanknoteStatus.multipleNotes
        ? 'multiple'
        : 'fifty thousand',
  );

  setUp(() {
    recognizer = FakeRecognizer();
    speech = FakeSpeechCoordinator();
    container = ProviderContainer(
      overrides: [
        evaluationRecognizerProvider.overrideWithValue(recognizer),
        evaluationSpeechProvider.overrideWithValue(speech),
      ],
    );
    subscription = container.listen(banknoteEvaluationProvider, (_, _) {});
    notifier = container.read(banknoteEvaluationProvider.notifier)..start();
  });
  tearDown(() {
    subscription.close();
    container.dispose();
  });

  testWidgets('evaluation starts idle with accessible controls and warning', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: BanknoteEvaluationApp()),
    );
    expect(find.text('Bắt đầu quét'), findsOneWidget);
    expect(find.text('Dừng đọc'), findsOneWidget);
    expect(find.textContaining('Không kiểm tra tiền thật/giả'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantics.dispose();
  });

  test('stable single note announced once per presence', () async {
    for (var i = 0; i < 6; i++) {
      await frame(i);
    }
    expect(
      container.read(banknoteEvaluationProvider).asData!.value.status,
      BanknoteStatus.recognized,
    );
    expect(speech.spokenUtterances, ['fifty thousand']);
  });
  test('stop rejects late inference, resume starts fresh', () async {
    recognizer.delayed = Completer();
    final pending = frame(0);
    notifier.stop();
    recognizer.delayed!.complete(const Right([note]));
    await pending;
    expect(
      container.read(banknoteEvaluationProvider).asData!.value.status,
      BanknoteStatus.paused,
    );
    expect(speech.spokenUtterances, isEmpty);
    recognizer.delayed = null;
    notifier.start();
    await frame(1);
    expect(
      container.read(banknoteEvaluationProvider).asData!.value.status,
      BanknoteStatus.stabilizing,
    );
  });
  test('multiple notes announce guidance without denomination', () async {
    recognizer.detections = [note, note];
    await frame(0);
    await frame(1);
    expect(
      container.read(banknoteEvaluationProvider).asData!.value.status,
      BanknoteStatus.multipleNotes,
    );
    expect(speech.spokenUtterances, ['multiple']);
  });
  test('camera session change resets stable evidence', () async {
    await frame(0);
    await frame(1);
    await notifier.process(
      createFakeCameraFrame(
        id: 'other',
        sessionId: 'new',
        timestamp: time.add(const Duration(seconds: 1)),
      ),
      (_) => 'new',
    );
    expect(
      container.read(banknoteEvaluationProvider).asData!.value.status,
      BanknoteStatus.stabilizing,
    );
    expect(speech.spokenUtterances, isEmpty);
  });
}
