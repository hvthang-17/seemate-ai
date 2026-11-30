import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../shared/assistance_contracts/assistance_contracts.dart';
import '../../assistance/presentation/assistance_providers.dart';
import '../domain/banknote_recognition.dart';
import '../domain/banknote_stability.dart';

/// Produces a recognizer owned by one active banknote session, lazily.
final banknoteRecognizerFactoryProvider =
    Provider<BanknoteRecognizerContract Function()>(
      (ref) => _MissingBanknoteRecognizer.new,
    );
final banknoteVoiceUnavailableProvider = StateProvider<bool>((ref) => false);
final banknoteRecognitionProvider =
    NotifierProvider<
      BanknoteRecognitionNotifier,
      AsyncValue<BanknoteRecognition>
    >(BanknoteRecognitionNotifier.new);

class BanknoteRecognitionNotifier
    extends Notifier<AsyncValue<BanknoteRecognition>> {
  final _stability = BanknoteStability();
  BanknoteRecognizerContract? _recognizer;
  String Function(BanknoteRecognition)? _formatter;
  String? _instruction;
  Object _session = Object();
  Object? _voiceRequest;
  DateTime? _lastFrame;
  bool _active = false;
  bool _busy = false;
  bool _automaticFeedback = false;
  Future<void>? _preferences;
  late SpeechCoordinatorContract _speech;

  @override
  AsyncValue<BanknoteRecognition> build() {
    _speech = ref.watch(speechCoordinatorProvider);
    ref.onDispose(() {
      _session = Object();
      _active = false;
      _releaseModel();
    });
    return const AsyncData(BanknoteRecognition(BanknoteStatus.paused));
  }

  void setFormatter(String Function(BanknoteRecognition) formatter) =>
      _formatter = formatter;
  void setInstruction(String instruction) => _instruction = instruction;

  void _releaseModel() {
    _recognizer?.dispose();
    _recognizer = null;
  }

  void start() {
    _session = Object();
    _active = true;
    _voiceRequest = null;
    _lastFrame = null;
    _stability.resume();
    _preferences = null;
    state = const AsyncData(BanknoteRecognition(BanknoteStatus.noNote));
    ref.read(banknoteVoiceUnavailableProvider.notifier).state = false;
    unawaited(_introduce(_session));
  }

  Future<void> _introduce(Object session) async {
    await _speech.stop();
    if (!_isCurrent(session, null) || _instruction == null) return;
    try {
      await _speech.speak(_instruction!, priority: SpeechPriority.normal);
    } on Exception {
      if (_isCurrent(session, null)) {
        ref.read(banknoteVoiceUnavailableProvider.notifier).state = true;
      }
    }
  }

  void resume() {
    unawaited(_speech.stop());
    start();
  }

  void stop() {
    _active = false;
    _voiceRequest = null;
    suspend();
    _stability.pause();
    state = const AsyncData(BanknoteRecognition(BanknoteStatus.paused));
    unawaited(_speech.stop());
  }

  /// Lifecycle suspension keeps logical scanning enabled, but discards evidence.
  void suspend() {
    _session = Object();
    _lastFrame = null;
    _stability.reset();
    _preferences = null;
    _releaseModel();
    state = AsyncData(
      BanknoteRecognition(
        _active ? BanknoteStatus.noNote : BanknoteStatus.paused,
      ),
    );
  }

  void beginVoiceInput(Object request) {
    // Preserve only the existing timestamped repeat candidate while STT runs.
    // The next frame's new requestSession resets temporal evidence.
    _session = Object();
    _lastFrame = null;
    _releaseModel();
    _preferences = null;
    _voiceRequest = request;
  }

  void endVoiceInput(Object request) {
    if (identical(_voiceRequest, request)) _voiceRequest = null;
  }

  Future<void> _loadPreferences(Object session) async {
    final result = await ref.read(preferencesRepoProvider).loadPreferences();
    if (!identical(_session, session)) return;
    _automaticFeedback =
        result.getRight().toNullable()?.spokenFeedbackEnabled ?? false;
  }

  Future<void> processFrame(
    CameraFrame frame, {
    bool Function()? isCurrentFrame,
  }) async {
    if (!_active ||
        _busy ||
        _voiceRequest != null ||
        (_lastFrame != null &&
            frame.timestamp.difference(_lastFrame!) <
                const Duration(milliseconds: 334))) {
      return;
    }
    _busy = true;
    _lastFrame = frame.timestamp;
    final session = _session;
    try {
      await (_preferences ??= _loadPreferences(session));
      if (!_isCurrent(session, isCurrentFrame)) return;
      final recognizer = _recognizer ??= ref.read(
        banknoteRecognizerFactoryProvider,
      )();
      final result = await recognizer.recognize(frame);
      if (!_isCurrent(session, isCurrentFrame)) return;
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
          if (_automaticFeedback &&
              recognition.announcement != BanknoteAnnouncement.none) {
            unawaited(_announce(recognition, session));
          }
        },
      );
    } finally {
      _busy = false;
    }
  }

  bool _isCurrent(Object session, bool Function()? current) =>
      _active &&
      _voiceRequest == null &&
      identical(_session, session) &&
      (current == null || current());

  Future<bool> repeat() async {
    final detection = _stability.repeat(DateTime.now());
    if (!_active || _voiceRequest != null || detection == null) return false;
    await _announce(
      BanknoteRecognition(BanknoteStatus.recognized, detection: detection),
      _session,
    );
    return true;
  }

  Future<void> _announce(
    BanknoteRecognition recognition,
    Object session,
  ) async {
    final formatter = _formatter;
    if (formatter == null || !_isCurrent(session, null)) return;
    try {
      final spoken = await _speech.speak(
        formatter(recognition),
        priority: SpeechPriority.low,
      );
      if (!_isCurrent(session, null) || spoken) return;
      final readiness = await _speech.checkVoiceReadiness();
      if (_isCurrent(session, null)) {
        ref.read(banknoteVoiceUnavailableProvider.notifier).state =
            !readiness.isAvailable || !readiness.isOffline;
      }
    } on Exception {
      if (_isCurrent(session, null)) {
        ref.read(banknoteVoiceUnavailableProvider.notifier).state = true;
      }
    }
  }
}

class _MissingBanknoteRecognizer implements BanknoteRecognizerContract {
  @override
  Future<Either<BanknoteFailure, List<BanknoteDetection>>> recognize(
    CameraFrame frame,
  ) async => const Left(BanknoteFailure.missingModel);
  @override
  void dispose() {}
}
