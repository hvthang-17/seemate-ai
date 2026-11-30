part of 'voice_command_button.dart';

extension _VoiceDispatch on _VoiceCommandButtonState {
  Future<void> _dispatch(
    AssistanceNotifier notifier,
    CommandResult result,
  ) async {
    final l10n = context.l10n;
    if (result.failure case final failure?) {
      final message = switch (failure) {
        VoiceCommandFailure.unavailable => l10n.voiceOfflineUnavailable,
        VoiceCommandFailure.permissionDenied => l10n.voiceMicrophoneDenied,
        VoiceCommandFailure.cancelled => null,
        VoiceCommandFailure.timeout ||
        VoiceCommandFailure.audioUnavailable ||
        VoiceCommandFailure.recognition => l10n.voiceNotUnderstood,
      };
      if (message != null) _show(message);
      return;
    }
    if (!result.isUnderstood) {
      _show(l10n.voiceNotUnderstood);
      return;
    }
    if (result.action != AssistanceAction.findObject) _awaitingTarget = false;
    if (_awaitingTarget && !result.isSupported) {
      _show(l10n.unsupportedObject);
      return;
    }
    final modeAction =
        result.action == AssistanceAction.recognizeObjects ||
        result.action == AssistanceAction.findObject ||
        result.action == AssistanceAction.readText ||
        result.action == AssistanceAction.recognizeBanknotes;
    if (widget.settingsContext && modeAction) Navigator.of(context).pop();
    switch (result.action) {
      case AssistanceAction.recognizeObjects:
        notifier.selectMode(AssistanceMode.objectRecognition);
        _show(l10n.modeRecognize);
      case AssistanceAction.findObject:
        final target = result.targetKey;
        if (target == null && result.isSupported) {
          _awaitingTarget = true;
          _show(l10n.voiceAskTarget);
          return;
        }
        _awaitingTarget = false;
        if (target == null || !v1DetectionLabels.containsValue(target)) {
          _show(l10n.unsupportedObject);
        } else {
          notifier.setTargetObject(target);
          _show(l10n.modeFind);
        }
      case AssistanceAction.readText:
        notifier.selectMode(AssistanceMode.textReading);
        _show(l10n.modeRead);
      case AssistanceAction.recognizeBanknotes:
        ref
            .read(banknoteRecognitionProvider.notifier)
            .setFormatter((value) => describeBanknote(l10n, value));
        notifier.selectMode(AssistanceMode.banknoteRecognition);
        _show(l10n.modeBanknote);
      case AssistanceAction.continueReading:
        notifier.resumeReading();
      case AssistanceAction.repeatReading:
        if (!await notifier.repeatReading() && mounted) {
          _show(l10n.voiceNoFreshResult);
        }
      case AssistanceAction.stopReading:
        ref.read(cameraSessionProvider)?.cancelCapture();
        await notifier.stopReading();
      case AssistanceAction.returnHome:
        if (widget.settingsContext) {
          Navigator.of(context).pop();
          return;
        }
        ref.read(cameraSessionProvider)?.cancelCapture();
        notifier.selectMode(AssistanceMode.idle);
      case AssistanceAction.captureText:
        if (ref.read(assistanceNotifierProvider).mode !=
            AssistanceMode.textReading) {
          _show(l10n.voiceCaptureRequiresTextMode);
          return;
        }
        final CameraSessionController? session = ref.read(
          cameraSessionProvider,
        );
        if (session == null ||
            session.status != CameraSessionStatus.previewing) {
          _show(l10n.ocrCaptureFailed);
          return;
        }
        await notifier.captureAndReadText(session.capturePreviewFrame);
      case AssistanceAction.openSettings:
        if (!widget.settingsContext) {
          final previousMode = ref.read(assistanceNotifierProvider).mode;
          notifier.suspendFeedback();
          unawaited(
            Navigator.of(context)
                .push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                )
                .then((_) async {
                  if (!mounted) return;
                  final current = ref.read(assistanceNotifierProvider);
                  if (current.mode == previousMode && !current.feedbackPaused) {
                    await notifier.resumeReading();
                  }
                }),
          );
        }
        final prefs = await ref.read(assistancePreferencesProvider.future);
        if (mounted) {
          _show(
            '${prefs.speechRate.toStringAsFixed(1)}x. ${l10n.speechRateIntro}',
          );
        }
      case AssistanceAction.increaseSpeechRate:
      case AssistanceAction.decreaseSpeechRate:
      case AssistanceAction.resetSpeechRate:
        final change = await ref
            .read(assistancePreferencesProvider.notifier)
            .adjustSpeechRate(switch (result.action) {
              AssistanceAction.increaseSpeechRate =>
                SpeechRateAdjustment.faster,
              AssistanceAction.decreaseSpeechRate =>
                SpeechRateAdjustment.slower,
              _ => SpeechRateAdjustment.reset,
            });
        if (!mounted) return;
        _show(switch (change) {
          SpeechRateChange.minimum => l10n.speechRateMinimum,
          SpeechRateChange.maximum => l10n.speechRateMaximum,
          SpeechRateChange.failed => l10n.saveError,
          SpeechRateChange.changed => l10n.speechRateSample,
        });
      case AssistanceAction.querySpeechRate:
        final prefs = await ref.read(assistancePreferencesProvider.future);
        if (mounted) {
          _show(
            '${l10n.speechRateLabel}: ${prefs.speechRate.toStringAsFixed(1)}x',
          );
        }
      case AssistanceAction.help:
        _show(l10n.voiceHelpCommands);
      case null:
        _show(l10n.voiceNotUnderstood);
    }
  }
}
