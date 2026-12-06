import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/assistance_contracts/assistance_contracts.dart';
import '../../assistance/presentation/assistance_providers.dart';

enum SpeechRateAdjustment { slower, faster, reset }

enum SpeechRateChange { changed, minimum, maximum, failed }

/// Shared persisted settings. Serialized patches avoid stale screen drafts
/// overwriting a newer voice adjustment.
final assistancePreferencesProvider =
    AsyncNotifierProvider<AssistancePreferencesNotifier, AssistancePreferences>(
      AssistancePreferencesNotifier.new,
    );

final onlinePolicySavingProvider = StateProvider<bool>((_) => false);

class AssistancePreferencesNotifier
    extends AsyncNotifier<AssistancePreferences> {
  static const minimumRate = 0.5;
  static const maximumRate = 2.0;
  static const rateStep = 0.1;
  static const defaultRate = 1.0;

  Future<void> _pending = Future.value();

  @override
  Future<AssistancePreferences> build() async {
    final result = await ref.read(preferencesRepoProvider).loadPreferences();
    return result.fold(
      (failure) => throw failure,
      (preferences) => preferences,
    );
  }

  Future<bool> patchPreferences(
    AssistancePreferences Function(AssistancePreferences current) transform,
  ) {
    final operation = _pending.then((_) async {
      try {
        final current = state.valueOrNull ?? await future;
        final next = transform(current);
        final saved = await ref
            .read(preferencesRepoProvider)
            .savePreferences(next);
        if (saved.isLeft()) return false;
        state = AsyncData(next);
        if (current.speechRate != next.speechRate ||
            current.spokenFeedbackEnabled != next.spokenFeedbackEnabled ||
            current.duplicateSuppressionInterval !=
                next.duplicateSuppressionInterval) {
          try {
            await applySpeechPreferences(
              ref.read(speechCoordinatorProvider),
              next,
            );
          } on Exception {
            // Persistence succeeded. A TTS failure does not roll back settings.
          }
        }
        return true;
      } on Object catch (_) {
        return false;
      }
    });
    _pending = operation.then((_) {});
    return operation;
  }

  Future<bool> saveOnlinePolicy({bool? enabled, bool? wifiOnly}) async {
    final saving = ref.read(onlinePolicySavingProvider.notifier);
    if (saving.state) return false;
    saving.state = true;
    try {
      return await patchPreferences(
        (current) =>
            current.copyWith(onlineEnabled: enabled, onlineWifiOnly: wifiOnly),
      );
    } finally {
      saving.state = false;
    }
  }

  Future<bool> setSpeechRate(double rate) => patchPreferences(
    (current) => current.copyWith(
      speechRate: (rate.clamp(minimumRate, maximumRate) * 10).round() / 10,
    ),
  );

  Future<SpeechRateChange> adjustSpeechRate(
    SpeechRateAdjustment adjustment,
  ) async {
    var outcome = SpeechRateChange.changed;
    final saved = await patchPreferences((current) {
      final rate = current.speechRate;
      if (adjustment == SpeechRateAdjustment.faster && rate >= maximumRate) {
        outcome = SpeechRateChange.maximum;
        return current;
      }
      if (adjustment == SpeechRateAdjustment.slower && rate <= minimumRate) {
        outcome = SpeechRateChange.minimum;
        return current;
      }
      final next = switch (adjustment) {
        SpeechRateAdjustment.slower => rate - rateStep,
        SpeechRateAdjustment.faster => rate + rateStep,
        SpeechRateAdjustment.reset => defaultRate,
      };
      return current.copyWith(
        speechRate: (next.clamp(minimumRate, maximumRate) * 10).round() / 10,
      );
    });
    return saved ? outcome : SpeechRateChange.failed;
  }
}
