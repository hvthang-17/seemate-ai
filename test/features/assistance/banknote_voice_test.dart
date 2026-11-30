import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agentic_starter/core/permissions/permission_service.dart';
import 'package:flutter_agentic_starter/features/assistance/domain/models/assistance_state.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_camera_providers.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_screen.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/presentation/banknote_recognition_provider.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/domain/banknote_recognition.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_agentic_starter/shared/i18n/generated/app_localizations.dart';

class _Granted implements PermissionService {
  @override
  Future<AppPermissionStatus> check(AppPermission p) async =>
      AppPermissionStatus.granted;
  @override
  Future<AppPermissionStatus> request(AppPermission p) async =>
      AppPermissionStatus.granted;
  @override
  Future<bool> openSettings() async => true;
}

void main() {
  testWidgets('spoken banknote mode and continue act on the shared mode', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final voice = FakeVoiceCommandService();
    final speech = FakeSpeechCoordinator();
    final container = ProviderContainer(
      overrides: [
        voiceCommandProvider.overrideWithValue(voice),
        speechCoordinatorProvider.overrideWithValue(speech),
        cameraPermissionProvider.overrideWithValue(_Granted()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AssistanceScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    voice.enqueueResult(CommandResult.parse('nhận diện tiền'));
    await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
    await tester.pumpAndSettle();
    expect(
      container.read(assistanceNotifierProvider).mode,
      AssistanceMode.banknoteRecognition,
    );
    voice.enqueueResult(CommandResult.parse('dừng đọc'));
    await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
    await tester.pumpAndSettle();
    expect(
      container.read(banknoteRecognitionProvider).asData!.value.status,
      BanknoteStatus.paused,
    );
    voice.enqueueResult(CommandResult.parse('tiếp tục đọc'));
    await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
    await tester.pumpAndSettle();
    expect(
      container.read(banknoteRecognitionProvider).asData!.value.status,
      BanknoteStatus.noNote,
    );
    voice.enqueueResult(CommandResult.parse('quay lại'));
    await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
    await tester.pumpAndSettle();
    expect(
      container.read(assistanceNotifierProvider).mode,
      AssistanceMode.idle,
    );
    voice.enqueueResult(CommandResult.parse('nghe lại'));
    await tester.tap(find.byTooltip('Bắt đầu nói lệnh'));
    await tester.pumpAndSettle();
    expect(
      find.text('Chưa có kết quả còn hiệu lực. Hãy quét lại hoặc chụp lại văn bản.'),
      findsOneWidget,
    );
    expect(
      container.read(assistanceNotifierProvider).mode,
      AssistanceMode.idle,
    );
  });
}
