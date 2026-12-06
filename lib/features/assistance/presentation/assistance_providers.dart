import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/assistance_contracts/assistance_contracts.dart';
import '../../../shared/i18n/generated/app_localizations.dart';
import '../../../core/camera/camera_session_controller.dart';
import '../../online_detection/data/online_image_capture.dart';
import '../../online_detection/domain/online_detection.dart';
import '../../online_detection/presentation/online_detection_provider.dart';
import '../domain/models/assistance_state.dart';
import '../../banknote_recognition/presentation/banknote_recognition_provider.dart';

final speechCoordinatorProvider = Provider<SpeechCoordinatorContract>((ref) {
  final coordinator = FakeSpeechCoordinator();
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

final objectDetectorProvider = Provider<ObjectDetectorContract>((ref) {
  final detector = FakeObjectDetector();
  ref.onDispose(detector.dispose);
  return detector;
});

final textReaderProvider = Provider<TextReaderContract>((ref) {
  final reader = FakeTextReader();
  ref.onDispose(reader.dispose);
  return reader;
});

final preferencesRepoProvider = Provider<AssistancePreferencesContract>((ref) {
  return FakeAssistancePreferencesRepository();
});

final voiceCommandProvider = Provider<VoiceCommandContract?>((ref) => null);

Future<void> applySpeechPreferences(
  SpeechCoordinatorContract coordinator,
  AssistancePreferences preferences,
) {
  coordinator.setSpokenFeedbackEnabled(preferences.spokenFeedbackEnabled);
  coordinator.updateSuppressionInterval(
    preferences.duplicateSuppressionInterval,
  );
  return coordinator.setSpeechRate(preferences.speechRate);
}

final assistanceNotifierProvider =
    NotifierProvider<AssistanceNotifier, AssistanceState>(
      AssistanceNotifier.new,
    );

class AssistanceNotifier extends Notifier<AssistanceState> {
  var _session = Object();
  CancellationToken? _ocrCancellation;
  bool _hasFrameInFlight = false;
  bool _feedbackPaused = false;
  Object? _voiceInputRequest;
  String? _detectionCameraSession;
  void Function()? _cancelOnline;

  Object get interactionEpoch => _session;

  Future<void> startOnlineDetection({
    required CameraSessionController camera,
    required OnlineTask task,
    String? target,
    required bool Function() maySend,
  }) {
    final online = ref.read(onlineDetectionProvider.notifier);
    _cancelOnline = online.cancel;
    final capture = ref.read(onlineJpegCaptureProvider(camera));
    final session = _session;
    bool isCurrent() =>
        identical(session, _session) &&
        !camera.isDisposed &&
        !hasVoiceInput &&
        maySend();
    return online.start(
      task: task,
      target: target,
      maySend: isCurrent,
      capture: (guard) async {
        // Allow the screen to apply the new camera mode before taking a frame.
        if (state.mode == AssistanceMode.onlineDetection) {
          await SchedulerBinding.instance.endOfFrame;
        }
        if (!guard()) return null;
        bool ready(CameraSessionStatus status) =>
            status == CameraSessionStatus.previewing ||
            status == CameraSessionStatus.streaming;
        if (!ready(camera.status)) {
          final status = await camera.statusStream
              .timeout(const Duration(seconds: 5))
              .firstWhere(
                (status) =>
                    ready(status) ||
                    status == CameraSessionStatus.permissionDenied ||
                    status == CameraSessionStatus.error ||
                    status == CameraSessionStatus.paused,
              );
          if (!ready(status) || !guard()) return null;
        }
        return capture(isCurrent: guard);
      },
      cancelCapture: camera.cancelCapture,
    );
  }

  @override
  AssistanceState build() {
    ref.onDispose(() {
      _session = Object();
      _ocrCancellation?.cancel();
    });
    return const AssistanceState();
  }

  void _invalidateSession() {
    _session = Object();
    _ocrCancellation?.cancel();
    _cancelOnline?.call();
    _cancelOnline = null;
  }

  void selectMode(AssistanceMode mode) {
    if (state.mode == mode && !_feedbackPaused) return;
    final previousMode = state.mode;
    _feedbackPaused = false;
    if (previousMode == AssistanceMode.banknoteRecognition) {
      ref.read(banknoteRecognitionProvider.notifier).stop();
    }
    if (previousMode == AssistanceMode.objectRecognition ||
        previousMode == AssistanceMode.targetSearch) {
      ref.invalidate(objectDetectorProvider);
    }

    _invalidateSession();
    unawaited(ref.read(speechCoordinatorProvider).stop());

    state = state.copyWith(
      mode: mode,
      feedbackPaused: false,
      clearTargetKey: mode != AssistanceMode.targetSearch,
      detectedObjects: const [],
      isProcessing: false,
      clearOcrResult: true,
      clearSpokenFeedback: true,
      clearErrorMessage: true,
      clearDetectionFailure: true,
      hasDetectionResult: false,
      ocrCaptureFailed: false,
      voiceUnavailable: false,
      statusMessage: switch (mode) {
        AssistanceMode.objectRecognition => 'Đang nhận diện đồ vật xung quanh',
        AssistanceMode.targetSearch => 'Đang tìm kiếm đồ vật được chọn',
        AssistanceMode.textReading => 'Sẵn sàng đọc văn bản',
        AssistanceMode.banknoteRecognition ||
        AssistanceMode.onlineDetection => null,
        AssistanceMode.idle => 'Đã dừng tất cả các chế độ',
      },
    );
    if (mode == AssistanceMode.banknoteRecognition) {
      ref.read(banknoteRecognitionProvider.notifier).start();
    }
  }

  void setTargetObject(ObjectKey key) {
    if (state.mode == AssistanceMode.targetSearch &&
        state.targetKey == key &&
        !_feedbackPaused) {
      return;
    }
    if (state.mode == AssistanceMode.banknoteRecognition) {
      ref.read(banknoteRecognitionProvider.notifier).stop();
    }
    _feedbackPaused = false;

    _invalidateSession();
    unawaited(ref.read(speechCoordinatorProvider).stop());
    state = state.copyWith(
      mode: AssistanceMode.targetSearch,
      feedbackPaused: false,
      targetKey: key,
      detectedObjects: const [],
      isProcessing: false,
      clearOcrResult: true,
      clearSpokenFeedback: true,
      statusMessage: 'Đang tìm ${key.vietnameseLabel}...',
      clearErrorMessage: true,
      clearDetectionFailure: true,
      hasDetectionResult: false,
      ocrCaptureFailed: false,
      voiceUnavailable: false,
    );
  }

  Future<void> processFrame(
    CameraFrame frame, {
    bool Function()? isCurrentFrame,
    bool announce = true,
  }) async {
    if (state.mode != AssistanceMode.objectRecognition &&
        state.mode != AssistanceMode.targetSearch) {
      frame.release();
      return;
    }

    if (_hasFrameInFlight) {
      frame.release();
      return;
    }

    final session = _session;
    _hasFrameInFlight = true;
    final changedCamera = _detectionCameraSession != frame.sessionId;
    if (changedCamera) ref.read(speechCoordinatorProvider).clearPendingScene();
    _detectionCameraSession = frame.sessionId;
    state = state.copyWith(
      isProcessing: true,
      detectedObjects: changedCamera ? const [] : null,
      hasDetectionResult: changedCamera ? false : null,
    );
    try {
      final detector = ref.read(objectDetectorProvider);
      final result = await detector.detect(
        frame,
        targetKey: state.targetKey,
        requestSession: session,
      );
      frame.release();
      if (!identical(session, _session)) return;
      if (isCurrentFrame != null && !isCurrentFrame()) {
        ref.read(speechCoordinatorProvider).clearPendingScene();
        state = state.copyWith(isProcessing: false);
        return;
      }

      result.fold<void>(
        (failure) {
          ref.read(speechCoordinatorProvider).clearPendingScene();
          state = state.copyWith(
            isProcessing: false,
            detectedObjects: const [],
            detectionFailure: failure,
          );
        },
        (result) {
          final detections = result.objects;
          state = state.copyWith(
            isProcessing: false,
            detectedObjects: detections,
            clearDetectionFailure: true,
            hasDetectionResult:
                result.readiness != DetectionReadiness.stabilizing,
          );

          if (detections.isEmpty) {
            ref.read(speechCoordinatorProvider).clearPendingScene();
            return;
          }
          if (!announce ||
              _feedbackPaused ||
              _voiceInputRequest != null ||
              state.voiceUnavailable) {
            return;
          }

          unawaited(_announceDetections(detections, session));
        },
      );
    } finally {
      _hasFrameInFlight = false;
      frame.release();
    }
  }

  Future<void> _announceDetections(
    List<DetectedObject> detections,
    Object session,
  ) async {
    SuppressionKey keyFor(DetectedObject object) =>
        SuppressionKey(objectKey: object.key, zone: object.zone);

    final isSearch = state.mode == AssistanceMode.targetSearch;
    final sorted = isSearch
        ? [detections.first]
        : ([...detections]..sort(
            (a, b) => a.boundingBox.centerX.compareTo(b.boundingBox.centerX),
          ));
    final descriptions = sorted
        .map((object) => object.toSpokenPhrase())
        .join('. ');
    final phrase = sorted.length == 1
        ? descriptions
        : lookupAppLocalizations(
            const Locale('vi'),
          ).detectedScene(sorted.length, descriptions);
    final coordinator = ref.read(speechCoordinatorProvider);
    final spoken = await coordinator.speak(
      phrase,
      priority: SpeechPriority.low,
      suppressionKey: isSearch
          ? keyFor(sorted.first)
          : DetectionSceneKey(sorted.map(keyFor)),
    );
    if (!identical(session, _session)) return;
    if (spoken) {
      state = state.copyWith(spokenFeedback: phrase);
    } else if (coordinator.currentState == SpeechState.error) {
      await _checkVoice(coordinator, session);
    }
  }

  Future<void> _checkVoice(
    SpeechCoordinatorContract coordinator,
    Object session,
  ) async {
    if (!identical(session, _session)) return;
    final readiness = await coordinator.checkVoiceReadiness();
    if (identical(session, _session) &&
        (!readiness.isAvailable || !readiness.isOffline)) {
      state = state.copyWith(voiceUnavailable: true);
    }
  }

  Future<void> captureAndReadText(
    Future<CameraFrame?> Function() captureFrame,
  ) async {
    if (state.mode != AssistanceMode.textReading || _hasFrameInFlight) {
      return;
    }

    final session = _session;
    final cancellation = CancellationToken();
    unawaited(ref.read(speechCoordinatorProvider).stop());
    _ocrCancellation = cancellation;
    _hasFrameInFlight = true;
    state = state.copyWith(
      isProcessing: true,
      clearErrorMessage: true,
      clearOcrResult: true,
      ocrCaptureFailed: false,
      voiceUnavailable: false,
      statusMessage: 'Đang trích xuất văn bản từ hình ảnh...',
    );

    CameraFrame? frame;
    try {
      frame = await captureFrame();
      if (!identical(session, _session)) return;
      if (frame == null) {
        state = state.copyWith(isProcessing: false, ocrCaptureFailed: true);
        return;
      }
      _feedbackPaused = false;
      state = state.copyWith(feedbackPaused: false);
      final reader = ref.read(textReaderProvider);
      final result = await reader.readText(frame, cancelToken: cancellation);
      frame.release();
      if (!identical(session, _session)) return;

      await result.fold(
        (failure) async {
          state = state.copyWith(
            isProcessing: false,
            errorMessage: 'Không thể đọc được văn bản trong ảnh',
          );
        },
        (ocrResult) async {
          state = state.copyWith(
            isProcessing: false,
            ocrResult: ocrResult,
            statusMessage: ocrResult.isEmpty
                ? 'Không tìm thấy văn bản'
                : 'Đã trích xuất văn bản',
          );

          if (ocrResult.isNotEmpty &&
              !_feedbackPaused &&
              _voiceInputRequest == null) {
            final coordinator = ref.read(speechCoordinatorProvider);
            final spoken = await coordinator.speak(
              ocrResult.fullText,
              priority: SpeechPriority.high,
            );
            if (!spoken) await _checkVoice(coordinator, session);
          }
        },
      );
    } finally {
      _ocrCancellation = null;
      _hasFrameInFlight = false;
      frame?.release();
    }
  }

  Future<void> stopReading() async {
    if (state.mode == AssistanceMode.banknoteRecognition) {
      ref.read(banknoteRecognitionProvider.notifier).stop();
    }
    _invalidateSession();
    _feedbackPaused = true;
    _voiceInputRequest = null;
    final voice = ref.read(voiceCommandProvider);
    if (voice != null) unawaited(voice.stopListening());
    state = state.copyWith(
      isProcessing: false,
      clearSpokenFeedback: true,
      statusMessage: 'Đã dừng đọc',
      feedbackPaused: true,
    );
    await ref.read(speechCoordinatorProvider).stop();
  }

  Future<void> resumeReading() async {
    _feedbackPaused = false;
    state = state.copyWith(feedbackPaused: false);
    if (state.mode == AssistanceMode.banknoteRecognition) {
      ref.read(banknoteRecognitionProvider.notifier).resume();
    } else if (state.mode == AssistanceMode.textReading) {
      await repeatReading();
    }
  }

  Future<bool> repeatReading() async {
    if (state.mode == AssistanceMode.banknoteRecognition) {
      return ref.read(banknoteRecognitionProvider.notifier).repeat();
    }
    final text = state.mode == AssistanceMode.textReading
        ? state.ocrResult?.fullText
        : null;
    if (text == null || text.isEmpty) return false;
    return ref
        .read(speechCoordinatorProvider)
        .speak(text, priority: SpeechPriority.high);
  }

  /// Touching the mic is also the offline, non-speech-dependent pause action.
  Future<void> pauseForMicrophone() {
    _feedbackPaused = true;
    _invalidateSession();
    if (state.mode == AssistanceMode.banknoteRecognition) {
      ref.read(banknoteRecognitionProvider.notifier).stop();
    }
    state = state.copyWith(feedbackPaused: true, isProcessing: false);
    return ref.read(speechCoordinatorProvider).stop();
  }

  Future<void> beginVoiceInput(Object request) {
    final stopped = pauseForMicrophone();
    _voiceInputRequest = request;
    if (state.mode == AssistanceMode.banknoteRecognition) {
      ref.read(banknoteRecognitionProvider.notifier).beginVoiceInput(request);
    }
    return stopped;
  }

  void endVoiceInput(Object request) {
    if (identical(_voiceInputRequest, request)) {
      _voiceInputRequest = null;
      if (state.mode == AssistanceMode.banknoteRecognition) {
        ref.read(banknoteRecognitionProvider.notifier).endVoiceInput(request);
      }
    }
  }

  bool get hasVoiceInput => _voiceInputRequest != null;

  bool isVoiceInputCurrent(Object request) =>
      identical(_voiceInputRequest, request);

  void suspendFeedback() {
    if (state.mode == AssistanceMode.banknoteRecognition) {
      ref.read(banknoteRecognitionProvider.notifier).suspend();
    }
    _invalidateSession();
    state = state.copyWith(isProcessing: false, clearSpokenFeedback: true);
    unawaited(ref.read(speechCoordinatorProvider).stop());
  }
}
