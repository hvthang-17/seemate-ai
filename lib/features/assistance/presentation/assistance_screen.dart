import 'dart:async';

import 'package:flutter/material.dart' hide ObjectKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/assistance_contracts/assistance_contracts.dart';
import '../../../shared/i18n/i18n.dart';
import '../../../shared/widgets/camera_result_text.dart';
import '../../object_detection/domain/v1_detection_catalog.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../online_detection/domain/online_detection.dart';
import '../../online_detection/presentation/online_detection_provider.dart';
import 'online_assistance_actions.dart';
import '../../banknote_recognition/presentation/banknote_result_panel.dart';
import '../../banknote_recognition/presentation/banknote_description.dart';
import '../../banknote_recognition/presentation/banknote_recognition_provider.dart';
import '../domain/models/assistance_state.dart';
import 'assistance_camera_panel.dart';
import 'assistance_camera_results.dart';
import 'assistance_mode_menu.dart';
import 'assistance_camera_providers.dart';
import 'assistance_providers.dart';
import 'voice_command_button.dart';

class AssistanceScreen extends ConsumerWidget {
  const AssistanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(assistanceNotifierProvider);
    final notifier = ref.read(assistanceNotifierProvider.notifier);
    final readingMoney = state.mode == AssistanceMode.banknoteRecognition;
    final readingText = state.mode == AssistanceMode.textReading;
    final showLiveDetection =
        ref.watch(cameraDetectionEnabledProvider) &&
        (state.mode == AssistanceMode.objectRecognition ||
            state.mode == AssistanceMode.targetSearch);

    final l10n = context.l10n;
    ref
        .read(banknoteRecognitionProvider.notifier)
        .setFormatter((result) => describeBanknote(l10n, result));
    ref
        .read(banknoteRecognitionProvider.notifier)
        .setInstruction(l10n.banknoteEvalWaiting);
    final online = state.mode == AssistanceMode.onlineDetection;
    final configured = ref.watch(onlineDetectionRepositoryProvider) != null;
    final onlineState = online ? ref.watch(onlineDetectionProvider) : null;
    ref.listen(onlineDetectionProvider, (previous, next) {
      if (ref.read(assistanceNotifierProvider).mode !=
              AssistanceMode.onlineDetection ||
          notifier.hasVoiceInput ||
          ModalRoute.isCurrentOf(context) == false ||
          (previous?.request?.id == next.request?.id &&
              previous?.phase == next.phase)) {
        return;
      }
      if (next.phase == OnlinePhase.uploading ||
          next.phase == OnlinePhase.completed ||
          next.phase == OnlinePhase.failed) {
        unawaited(
          ref
              .read(speechCoordinatorProvider)
              .speak(
                describeOnlineState(l10n, next),
                priority: SpeechPriority.high,
              ),
        );
      }
    });
    final idle = state.mode == AssistanceMode.idle;
    final modeName = switch (state.mode) {
      AssistanceMode.idle => null,
      AssistanceMode.objectRecognition => l10n.modeRecognize,
      AssistanceMode.targetSearch => l10n.modeFind,
      AssistanceMode.textReading => l10n.modeRead,
      AssistanceMode.banknoteRecognition => l10n.modeBanknote,
      AssistanceMode.onlineDetection =>
        onlineState?.request?.task == OnlineTask.find
            ? l10n.modeFind
            : l10n.onlineAction,
    };
    final results = switch (state.mode) {
      AssistanceMode.idle => const SizedBox.shrink(),
      AssistanceMode.objectRecognition ||
      AssistanceMode.targetSearch => CameraObjectResults(state),
      AssistanceMode.textReading => CameraTextResult(state),
      AssistanceMode.banknoteRecognition => const BanknoteResultPanel(),
      AssistanceMode.onlineDetection => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onlineState != null)
            CameraResultText(
              describeOnlineState(l10n, onlineState),
              liveRegion: true,
            ),
          if (onlineState?.request?.task == OnlineTask.find)
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => repeatOnlineAction(context, ref),
              child: Text(l10n.onlineContinue),
            ),
        ],
      ),
    };

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: Text(
          l10n.homeTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: idle
            ? null
            : BackButton(
                onPressed: () {
                  ref.read(cameraSessionProvider)?.cancelCapture();
                  notifier.selectMode(AssistanceMode.idle);
                },
              ),
        actions: [
          IconButton.outlined(
            constraints: const BoxConstraints.tightFor(width: 64, height: 64),
            iconSize: 32,
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settingsTitle,
            onPressed: () async {
              final previousMode = state.mode;
              notifier.suspendFeedback();
              await Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              );
              if (!context.mounted) return;
              final current = ref.read(assistanceNotifierProvider);
              if (current.mode == previousMode && !current.feedbackPaused) {
                await notifier.resumeReading();
              }
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        bottom: true,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compactHeight =
                    constraints.maxHeight < 300 && constraints.maxWidth >= 480;
                final camera = AssistanceCameraPanel(
                  active: !idle,
                  overlay: const VoiceCommandButton(
                    overlay: true,
                    expanded: true,
                  ),
                  header: modeName == null
                      ? null
                      : CameraResultText(
                          l10n.cameraModeTitle(modeName),
                          heading: true,
                        ),
                  analyzeFrames:
                      readingMoney ||
                      showLiveDetection &&
                          state.detectionFailure is! ModelNotLoadedFailure &&
                          state.detectionFailure
                              is! DetectorInitializationFailure &&
                          state.detectionFailure
                              is! UnsupportedDetectionTargetFailure,
                  onCaptureText: readingText
                      ? notifier.captureAndReadText
                      : null,
                  isReadingText: readingText && state.isProcessing,
                  onSuspend: notifier.suspendFeedback,
                  child:
                      state.feedbackPaused && !readingMoney && !online && !idle
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CameraResultText(
                              l10n.cameraReadingPaused,
                              liveRegion: true,
                            ),
                            results,
                          ],
                        )
                      : results,
                );
                final menu = ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: compactHeight
                        ? constraints.maxHeight
                        : MediaQuery.sizeOf(context).height * 0.32,
                  ),
                  child: AssistanceModeMenu(
                    selectedMode: state.mode,
                    onRecognize: () =>
                        notifier.selectMode(AssistanceMode.objectRecognition),
                    onFind: () => _showTargetPicker(context, ref, configured),
                    onOnline: configured
                        ? () =>
                              runOnlineAction(context, ref, OnlineTask.analyze)
                        : null,
                    onRead: () =>
                        notifier.selectMode(AssistanceMode.textReading),
                    onBanknote: () =>
                        notifier.selectMode(AssistanceMode.banknoteRecognition),
                  ),
                );
                if (compactHeight) {
                  return Row(
                    children: [
                      Expanded(child: camera),
                      SizedBox(width: constraints.maxWidth * 0.45, child: menu),
                    ],
                  );
                }
                return Column(
                  children: [
                    Expanded(child: camera),
                    menu,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showTargetPicker(
    BuildContext context,
    WidgetRef ref,
    bool configured,
  ) async {
    final targets = v1DetectionLabels.values.toList(growable: false);
    final addName = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  context.l10n.selectTargetTitle,
                  style: const TextStyle(
                    fontSize: 18.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (configured)
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: Text(context.l10n.onlineEnterTarget),
                ),
              const Divider(height: 1.0),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: targets.length,
                  itemBuilder: (ctx, idx) {
                    final key = targets[idx];
                    return ListTile(
                      minTileHeight: 56,
                      minVerticalPadding: 12,
                      title: Text(
                        Localizations.localeOf(context).languageCode == 'vi'
                            ? key.vietnameseLabel
                            : key.englishLabel,
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        ref
                            .read(assistanceNotifierProvider.notifier)
                            .setTargetObject(key);
                        Navigator.of(sheetContext).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
    if (!context.mounted || addName != true) return;
    final strings = context.l10n;
    var name = '';
    final target = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(strings.onlineEnterTarget),
        content: TextField(
          autofocus: true,
          maxLength: 80,
          decoration: InputDecoration(labelText: strings.onlineTargetLabel),
          onChanged: (value) => name = value,
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.onlineConsentCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(name.trim()),
            child: Text(strings.modeFind),
          ),
        ],
      ),
    );
    if (!context.mounted || target == null || target.isEmpty) return;
    await runSearchAction(context, ref, CommandResult.parse('tìm $target'));
  }
}
