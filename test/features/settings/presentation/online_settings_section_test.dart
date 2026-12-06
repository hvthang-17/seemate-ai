import 'package:flutter/material.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/settings/presentation/online_settings_section.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_agentic_starter/shared/i18n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'touch consent can be declined and failed saves do not enable uploads',
    (tester) async {
      final preferences = FakeAssistancePreferencesRepository(failOnSave: true);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesRepoProvider.overrideWithValue(preferences),
            voiceCommandProvider.overrideWithValue(null),
          ],
          child: const MaterialApp(
            locale: Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: OnlineSettingsSection()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final toggle = find.text('Cho phép phân tích online');
      final wifi = find.widgetWithText(SwitchListTile, 'Chỉ gửi qua Wi-Fi');
      expect(tester.widget<SwitchListTile>(wifi).value, isTrue);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.textContaining('Google Gemini'), findsOneWidget);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(preferences.current.onlineEnabled, isFalse);

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đồng ý'));
      await tester.pumpAndSettle();
      expect(preferences.current.onlineEnabled, isFalse);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Cho phép phân tích online'),
            )
            .value,
        isFalse,
      );

      preferences.failOnSave = false;
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đồng ý'));
      await tester.pumpAndSettle();
      expect(preferences.current.onlineEnabled, isTrue);
      await tester.tap(wifi);
      await tester.pumpAndSettle();
      expect(preferences.current.onlineWifiOnly, isFalse);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(preferences.current.onlineEnabled, isFalse);
    },
  );
}
