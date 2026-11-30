import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/settings/presentation/assistance_preferences_provider.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';

void main() {
  late FakeAssistancePreferencesRepository repository;
  late FakeSpeechCoordinator speech;
  late ProviderContainer container;

  setUp(() {
    repository = FakeAssistancePreferencesRepository();
    speech = FakeSpeechCoordinator();
    container = ProviderContainer(
      overrides: [
        preferencesRepoProvider.overrideWithValue(repository),
        speechCoordinatorProvider.overrideWithValue(speech),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    speech.dispose();
  });

  test(
    'serializes voice steps and unrelated screen patches without lost updates',
    () async {
      await container.read(assistancePreferencesProvider.future);
      final notifier = container.read(assistancePreferencesProvider.notifier);
      await Future.wait([
        notifier.adjustSpeechRate(SpeechRateAdjustment.faster),
        notifier.adjustSpeechRate(SpeechRateAdjustment.faster),
        notifier.patchPreferences(
          (current) => current.copyWith(spokenFeedbackEnabled: false),
        ),
      ]);
      expect(repository.current.speechRate, 1.2);
      expect(repository.current.spokenFeedbackEnabled, isFalse);
      expect(speech.speechRate, 1.2);
      final restarted = ProviderContainer(
        overrides: [preferencesRepoProvider.overrideWithValue(repository)],
      );
      addTearDown(restarted.dispose);
      expect(
        (await restarted.read(assistancePreferencesProvider.future)).speechRate,
        1.2,
      );
    },
  );

  test('bounds and reset reuse existing rate range', () async {
    await container.read(assistancePreferencesProvider.future);
    final notifier = container.read(assistancePreferencesProvider.notifier);
    await notifier.setSpeechRate(2);
    expect(
      await notifier.adjustSpeechRate(SpeechRateAdjustment.faster),
      SpeechRateChange.maximum,
    );
    expect(repository.current.speechRate, 2);
    await notifier.setSpeechRate(0.5);
    expect(
      await notifier.adjustSpeechRate(SpeechRateAdjustment.slower),
      SpeechRateChange.minimum,
    );
    expect(
      await notifier.adjustSpeechRate(SpeechRateAdjustment.reset),
      SpeechRateChange.changed,
    );
    expect(repository.current.speechRate, 1);
  });

  test(
    'save failure keeps prior rate and does not apply an unsaved change',
    () async {
      await container.read(assistancePreferencesProvider.future);
      repository.failOnSave = true;
      final notifier = container.read(assistancePreferencesProvider.notifier);
      expect(
        await notifier.adjustSpeechRate(SpeechRateAdjustment.faster),
        SpeechRateChange.failed,
      );
      expect(repository.current.speechRate, 1);
      expect(
        container.read(assistancePreferencesProvider).requireValue.speechRate,
        1,
      );
      expect(speech.speechRate, 1);
      repository.failOnSave = false;
      expect(
        await notifier.adjustSpeechRate(SpeechRateAdjustment.faster),
        SpeechRateChange.changed,
      );
      expect(repository.current.speechRate, 1.1);
    },
  );
}
