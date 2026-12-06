import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/settings/presentation/settings_screen.dart';
import 'package:flutter_agentic_starter/features/settings/presentation/assistance_preferences_provider.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_agentic_starter/shared/i18n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'touch rate controls persist and Save preserves a newer voice rate',
    (tester) async {
      final repository = FakeAssistancePreferencesRepository();
      final container = ProviderContainer(
        overrides: [preferencesRepoProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final strings = AppLocalizations.of(
        tester.element(find.byType(SettingsScreen)),
      );
      await tester.tap(find.text(strings.speechFaster));
      await tester.pumpAndSettle();
      expect(repository.current.speechRate, 1.1);
      await container
          .read(assistancePreferencesProvider.notifier)
          .adjustSpeechRate(SpeechRateAdjustment.faster);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.save));
      await tester.pumpAndSettle();
      expect(repository.current.speechRate, 1.2);
      await tester.tap(find.text(strings.speechRateDefault));
      await tester.pumpAndSettle();
      expect(repository.current.speechRate, 1);
    },
  );

  testWidgets('loads and displays initial preferences, saves updates', (
    tester,
  ) async {
    final fakeRepo = FakeAssistancePreferencesRepository(
      initialPreferences: const AssistancePreferences(
        speechRate: 1.0,
        duplicateSuppressionInterval: Duration(seconds: 2),
        spokenFeedbackEnabled: true,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesRepoProvider.overrideWithValue(fakeRepo)],
        child: const MaterialApp(
          locale: Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cài đặt'), findsOneWidget);
    final appearance = find.widgetWithText(SwitchListTile, 'Giao diện tối');
    expect(tester.widget<SwitchListTile>(appearance).value, isTrue);
    await tester.tap(appearance);
    await tester.pumpAndSettle();
    expect(fakeRepo.current.appearance, AssistanceAppearance.light);
    expect(tester.widget<SwitchListTile>(appearance).value, isFalse);
    expect(find.textContaining('Tốc độ đọc giọng nói: 1.0x'), findsOneWidget);
    expect(
      find.textContaining('Khoảng thời gian chống lặp thông báo (giây): 2s'),
      findsOneWidget,
    );
    expect(find.text('Phản hồi bằng giọng nói'), findsOneWidget);

    // Tap Save button
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(find.text('Đã lưu cài đặt thành công'), findsOneWidget);
  });

  for (final retry in [true, false]) {
    testWidgets(
      retry
          ? 'retries a failed load and displays the saved values'
          : 'does not overwrite stored settings after a failed load',
      (tester) async {
        final repo = FakeAssistancePreferencesRepository(
          initialPreferences: const AssistancePreferences(speechRate: 1.5),
          failOnLoad: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [preferencesRepoProvider.overrideWithValue(repo)],
            child: const MaterialApp(
              locale: Locale('vi'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final warning = find.textContaining('Không thể tải cài đặt đã lưu');
        expect(warning, findsOneWidget);
        if (retry) {
          repo.failOnLoad = false;
          await tester.tap(find.text('Thử lại'));
        } else {
          await tester.tap(find.text('Lưu'));
        }
        await tester.pumpAndSettle();

        if (retry) {
          expect(warning, findsNothing);
          expect(find.textContaining('1.5x'), findsOneWidget);
        } else {
          expect(warning, findsOneWidget);
          expect(repo.current.speechRate, 1.5);
          expect(find.text('Đã lưu cài đặt thành công'), findsNothing);
        }
      },
    );
  }
}
