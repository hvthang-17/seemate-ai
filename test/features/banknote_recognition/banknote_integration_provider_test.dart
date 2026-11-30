import 'dart:async';

import 'package:flutter_agentic_starter/features/assistance/domain/models/assistance_state.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/domain/banknote_recognition.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/presentation/banknote_recognition_provider.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const note = BanknoteDetection(
  denomination: BanknoteDenomination.vnd50000,
  confidence: 0.95,
  boundingBox: BoundingBox(left: 0.1, top: 0.1, width: 0.5, height: 0.4),
);

class _Recognizer implements BanknoteRecognizerContract {
  List<BanknoteDetection> detections = const [note];
  Completer<Either<BanknoteFailure, List<BanknoteDetection>>>? pending;
  bool disposed = false;
  int calls = 0;
  @override
  Future<Either<BanknoteFailure, List<BanknoteDetection>>> recognize(
    CameraFrame frame,
  ) async {
    calls++;
    return pending == null ? Right(detections) : pending!.future;
  }

  @override
  void dispose() => disposed = true;
}

void main() {
  late ProviderContainer container;
  late _Recognizer recognizer;
  late FakeSpeechCoordinator speech;
  var frameNumber = 0;
  late DateTime origin;
  CameraFrame frame() => createFakeCameraFrame(
    id: 'money-${frameNumber++}',
    timestamp: origin.add(Duration(milliseconds: frameNumber * 400)),
  );
  setUp(() {
    frameNumber = 0;
    origin = DateTime.now().subtract(const Duration(milliseconds: 1200));
    recognizer = _Recognizer();
    speech = FakeSpeechCoordinator();
    container = ProviderContainer(
      overrides: [
        speechCoordinatorProvider.overrideWithValue(speech),
        banknoteRecognizerFactoryProvider.overrideWithValue(() => recognizer),
      ],
    );
    container
        .read(banknoteRecognitionProvider.notifier)
        .setFormatter(
          (result) => result.status == BanknoteStatus.multipleNotes
              ? 'multiple'
              : 'fifty thousand',
        );
  });
  tearDown(() {
    container.dispose();
    speech.dispose();
  });

  Future<void> recognize() async {
    for (var i = 0; i < 3; i++) {
      await container
          .read(banknoteRecognitionProvider.notifier)
          .processFrame(frame());
    }
    await Future<void>.delayed(Duration.zero);
  }

  test(
    'money mode recognizes once; Stop and resume require new evidence',
    () async {
      final assistance = container.read(assistanceNotifierProvider.notifier);
      assistance.selectMode(AssistanceMode.banknoteRecognition);
      await recognize();
      expect(speech.spokenUtterances, ['fifty thousand']);
      await container
          .read(banknoteRecognitionProvider.notifier)
          .processFrame(frame());
      expect(speech.spokenUtterances, hasLength(1));
      await assistance.stopReading();
      final calls = recognizer.calls;
      await container
          .read(banknoteRecognitionProvider.notifier)
          .processFrame(frame());
      expect(recognizer.calls, calls);
      expect(recognizer.disposed, true);
      container.read(banknoteRecognitionProvider.notifier).resume();
      await recognize();
      expect(speech.spokenUtterances, hasLength(2));
    },
  );

  test(
    'mode switch rejects pending inference and releases owned adapter',
    () async {
      final assistance = container.read(assistanceNotifierProvider.notifier);
      assistance.selectMode(AssistanceMode.banknoteRecognition);
      recognizer.pending = Completer();
      final pending = container
          .read(banknoteRecognitionProvider.notifier)
          .processFrame(frame());
      await Future<void>.delayed(Duration.zero);
      assistance.selectMode(AssistanceMode.textReading);
      recognizer.pending!.complete(const Right([note]));
      await pending;
      expect(recognizer.disposed, true);
      expect(speech.spokenUtterances, isEmpty);
      expect(
        container.read(banknoteRecognitionProvider).asData!.value.status,
        BanknoteStatus.paused,
      );
    },
  );

  test(
    'voice input pauses frames and prevents automatic or stale repeat',
    () async {
      final assistance = container.read(assistanceNotifierProvider.notifier);
      assistance.selectMode(AssistanceMode.banknoteRecognition);
      await recognize();
      final request = Object();
      await assistance.beginVoiceInput(request);
      final calls = recognizer.calls;
      await container
          .read(banknoteRecognitionProvider.notifier)
          .processFrame(frame());
      expect(recognizer.calls, calls);
      assistance.endVoiceInput(request);
      await container.read(banknoteRecognitionProvider.notifier).repeat();
      expect(speech.spokenUtterances, hasLength(1));
      await assistance.stopReading();
      assistance.endVoiceInput(request);
      await container.read(banknoteRecognitionProvider.notifier).repeat();
      expect(speech.spokenUtterances, hasLength(1));
    },
  );

  test('expired result after voice input is not read again', () async {
    origin = DateTime.now().subtract(const Duration(seconds: 8));
    final assistance = container.read(assistanceNotifierProvider.notifier);
    assistance.selectMode(AssistanceMode.banknoteRecognition);
    await recognize();
    final request = Object();
    await assistance.beginVoiceInput(request);
    assistance.endVoiceInput(request);
    expect(
      await container.read(banknoteRecognitionProvider.notifier).repeat(),
      false,
    );
    expect(speech.spokenUtterances, hasLength(1));
  });

  test('multiple notes do not emit a denomination', () async {
    container
        .read(assistanceNotifierProvider.notifier)
        .selectMode(AssistanceMode.banknoteRecognition);
    recognizer.detections = const [note, note];
    await recognize();
    expect(speech.spokenUtterances, ['multiple']);
  });

  test(
    'automatic speech honors disabled setting; explicit repeat remains available',
    () async {
      await container
          .read(preferencesRepoProvider)
          .savePreferences(
            const AssistancePreferences(spokenFeedbackEnabled: false),
          );
      container
          .read(assistanceNotifierProvider.notifier)
          .selectMode(AssistanceMode.banknoteRecognition);
      await recognize();
      expect(speech.spokenUtterances, isEmpty);
      await container.read(banknoteRecognitionProvider.notifier).repeat();
      expect(speech.spokenUtterances, ['fifty thousand']);
    },
  );
}
