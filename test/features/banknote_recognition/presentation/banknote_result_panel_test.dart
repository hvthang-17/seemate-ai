import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/domain/banknote_recognition.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/presentation/banknote_recognition_provider.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/presentation/banknote_result_panel.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_agentic_starter/shared/i18n/generated/app_localizations.dart';

class _ResultNotifier extends BanknoteRecognitionNotifier {
  _ResultNotifier(this.result);
  final AsyncValue<BanknoteRecognition> result;

  @override
  AsyncValue<BanknoteRecognition> build() => result;
}

void main() {
  Future<void> mount(
    WidgetTester tester,
    AsyncValue<BanknoteRecognition> result, {
    bool voiceUnavailable = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          banknoteRecognitionProvider.overrideWith(
            () => _ResultNotifier(result),
          ),
          banknoteVoiceUnavailableProvider.overrideWith(
            (ref) => voiceUnavailable,
          ),
        ],
        child: const MaterialApp(
          locale: Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: BanknoteResultPanel()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('recognized banknote retains result without secondary controls', (
    tester,
  ) async {
    await mount(
      tester,
      const AsyncData(
        BanknoteRecognition(
          BanknoteStatus.recognized,
          detection: BanknoteDetection(
            denomination: BanknoteDenomination.vnd50000,
            confidence: 0.95,
            boundingBox: BoundingBox(
              left: 0.1,
              top: 0.1,
              width: 0.7,
              height: 0.7,
            ),
          ),
        ),
      ),
    );
    final strings = AppLocalizations.of(
      tester.element(find.byType(BanknoteResultPanel)),
    );
    expect(find.text(strings.banknoteEvalVnd50000), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(ExpansionTile), findsNothing);
    expect(find.text(strings.banknoteWarning), findsNothing);
    expect(find.text(strings.banknoteEvalRepeat), findsNothing);
    expect(find.text(strings.banknoteContinue), findsNothing);
  });

  testWidgets('missing model and offline voice errors remain accessible', (
    tester,
  ) async {
    await mount(
      tester,
      AsyncError(BanknoteFailure.missingModel, StackTrace.empty),
      voiceUnavailable: true,
    );
    final strings = AppLocalizations.of(
      tester.element(find.byType(BanknoteResultPanel)),
    );
    expect(find.text(strings.banknoteMissing), findsOneWidget);
    expect(find.text(strings.offlineVoiceUnavailable), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
  });
}
