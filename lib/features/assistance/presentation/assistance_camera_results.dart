import 'package:flutter/material.dart';

import '../../../shared/assistance_contracts/assistance_contracts.dart';
import '../../../shared/i18n/i18n.dart';
import '../../../shared/widgets/camera_result_text.dart';
import '../domain/models/assistance_state.dart';

class CameraTextResult extends StatelessWidget {
  const CameraTextResult(this.state, {super.key});

  final AssistanceState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = state.ocrCaptureFailed
        ? l10n.ocrCaptureFailed
        : state.errorMessage != null
        ? l10n.ocrReadFailed
        : state.isProcessing
        ? l10n.cameraReadingText
        : state.ocrResult?.isEmpty == true
        ? l10n.ocrEmptyFeedback
        : l10n.cameraTextReady;
    final result = state.ocrResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (result != null && result.isNotEmpty)
          CameraResultText(result.fullText, selectable: true)
        else
          CameraResultText(message, liveRegion: true),
        if (state.voiceUnavailable)
          CameraResultText(l10n.offlineVoiceUnavailable, liveRegion: true),
      ],
    );
  }
}

class CameraObjectResults extends StatelessWidget {
  const CameraObjectResults(this.state, {super.key});

  final AssistanceState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = switch (state.detectionFailure) {
      ModelNotLoadedFailure() => l10n.detectionModelUnavailable,
      DetectorInitializationFailure() => l10n.detectionInitializationFailed,
      UnsupportedDetectionTargetFailure() => l10n.unsupportedObject,
      DetectionFailure() => l10n.detectionFailed,
      null =>
        state.hasDetectionResult
            ? l10n.noDetectionFeedback
            : l10n.detectionWaiting,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.targetKey case final target?)
          CameraResultText(l10n.cameraFindingTarget(target.vietnameseLabel)),
        if (state.detectedObjects.isEmpty)
          CameraResultText(message, liveRegion: true),
        for (final obj in state.detectedObjects)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CameraResultText(obj.key.vietnameseLabel),
                Wrap(
                  spacing: 12,
                  children: [
                    CameraResultText(
                      l10n.cameraObjectPosition(obj.zone.vietnameseLabel),
                    ),
                    CameraResultText(
                      '${(obj.confidence * 100).toStringAsFixed(0)}%',
                    ),
                  ],
                ),
                ExpansionTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  tilePadding: EdgeInsets.zero,
                  title: CameraResultText(l10n.detectionDetails),
                  children: [
                    CameraResultText(
                      l10n.detectionBounds(
                        obj.label,
                        [
                          obj.boundingBox.left,
                          obj.boundingBox.top,
                          obj.boundingBox.right,
                          obj.boundingBox.bottom,
                        ].map((value) => value.toStringAsFixed(3)).join(', '),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (state.voiceUnavailable)
          CameraResultText(l10n.offlineVoiceUnavailable, liveRegion: true),
      ],
    );
  }
}
