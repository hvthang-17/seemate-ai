import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/assistance_contracts/frame_session_contract.dart';
import '../../../shared/assistance_contracts/speech_coordinator_contract.dart';
import '../../speech/data/android_speech_coordinator.dart';
import '../data/onnx_banknote_recognizer.dart';
import '../domain/banknote_recognition.dart';
import '../domain/banknote_stability.dart';

final evaluationRecognizerProvider =
    Provider.autoDispose<BanknoteRecognizerContract>((ref) {
      final recognizer = OnnxBanknoteRecognizer();
      ref.onDispose(recognizer.dispose);
      return recognizer;
    });
final evaluationSpeechProvider =
    Provider.autoDispose<SpeechCoordinatorContract>((ref) {
      final speech = AndroidSpeechCoordinator();
      ref.onDispose(speech.dispose);
      return speech;
    });
final banknoteEvaluationProvider =
    AutoDisposeNotifierProvider<
      BanknoteEvaluationNotifier,
      AsyncValue<BanknoteRecognition>
    >(BanknoteEvaluationNotifier.new);

class BanknoteEvaluationNotifier
    extends AutoDisposeNotifier<AsyncValue<BanknoteRecognition>> {
  final _stability = BanknoteStability();
  Object _session = Object();
  DateTime? _lastFrame;
  bool _busy = false;
  bool _active = false;
  bool _speaking = false;
  late BanknoteRecognizerContract _recognizer;
  late SpeechCoordinatorContract _speech;

  @override
  AsyncValue<BanknoteRecognition> build() {
    _recognizer = ref.watch(evaluationRecognizerProvider);
    _speech = ref.watch(evaluationSpeechProvider);
    ref.onDispose(() {
      _active = false;
      _session = Object();
    });
    return const AsyncData(BanknoteRecognition(BanknoteStatus.paused));
  }

  void start() {
    _session = Object();
    _active = true;
    _lastFrame = null;
    _stability.resume();
    state = const AsyncData(BanknoteRecognition(BanknoteStatus.noNote));
  }

  void stop() {
    _active = false;
    _session = Object();
    _stability.pause();
    state = const AsyncData(BanknoteRecognition(BanknoteStatus.paused));
    unawaited(_speech.stop());
  }

  Future<void> process(
    CameraFrame frame,
    String Function(BanknoteRecognition) describe,
  ) async {
    if (!_active ||
        _busy ||
        (_lastFrame != null &&
            frame.timestamp.difference(_lastFrame!) <
                const Duration(milliseconds: 334))) {
      return;
    }
    _lastFrame = frame.timestamp;
    _busy = true;
    final session = _session;
    try {
      final result = await _recognizer.recognize(frame);
      if (!_active || !identical(session, _session)) return;
      result.fold(
        (failure) {
          _stability.reset();
          state = AsyncError(failure, StackTrace.current);
        },
        (detections) {
          final recognition = _stability.update(
            detections,
            timestamp: frame.timestamp,
            frameId: frame.id,
            context: (
              cameraSessionId: frame.sessionId,
              rotationDegrees: frame.rotationDegrees,
              width: frame.width,
              height: frame.height,
              requestSession: session,
            ),
          );
          state = AsyncData(recognition);
          if (recognition.announcement != BanknoteAnnouncement.none) {
            unawaited(_speak(describe(recognition), session));
          }
        },
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> repeat(String Function(BanknoteRecognition) describe) async {
    final detection = _stability.repeat(DateTime.now());
    if (!_active || detection == null) return;
    await _speak(
      describe(
        BanknoteRecognition(BanknoteStatus.recognized, detection: detection),
      ),
      _session,
    );
  }

  Future<void> _speak(String text, Object session) async {
    if (_speaking || !_active || !identical(session, _session)) return;
    _speaking = true;
    try {
      await _speech.speak(text);
    } on Exception {
      // UI retains the recognized value; speech engine readiness is separate.
    } finally {
      _speaking = false;
    }
  }
}
