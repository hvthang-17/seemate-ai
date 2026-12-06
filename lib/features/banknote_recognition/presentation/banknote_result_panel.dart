import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/i18n/i18n.dart';
import '../../../shared/widgets/camera_result_text.dart';
import '../domain/banknote_recognition.dart';
import 'banknote_description.dart';
import 'banknote_recognition_provider.dart';

class BanknoteResultPanel extends ConsumerWidget {
  const BanknoteResultPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(banknoteRecognitionProvider);
    final l10n = context.l10n;
    final voiceUnavailable = ref.watch(banknoteVoiceUnavailableProvider);
    final message = switch (result) {
      AsyncData(:final value) => describeBanknote(l10n, value),
      AsyncError(:final error) =>
        error == BanknoteFailure.missingModel
            ? l10n.banknoteMissing
            : l10n.banknoteEvalFailed,
      _ => l10n.banknoteEvalWaiting,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CameraResultText(message, liveRegion: true),
        if (voiceUnavailable)
          CameraResultText(l10n.offlineVoiceUnavailable, liveRegion: true),
      ],
    );
  }
}
