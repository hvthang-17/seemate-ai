import 'package:flutter_agentic_starter/core/camera/camera_session_controller.dart';
import 'package:flutter_agentic_starter/core/permissions/permission_service.dart';
import 'package:flutter_agentic_starter/features/assistance/domain/models/assistance_state.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_camera_providers.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/domain/banknote_recognition.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/presentation/banknote_recognition_provider.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _Permission implements PermissionService {
  @override
  Future<AppPermissionStatus> check(AppPermission permission) async =>
      AppPermissionStatus.granted;
  @override
  Future<AppPermissionStatus> request(AppPermission permission) async =>
      AppPermissionStatus.granted;
  @override
  Future<bool> openSettings() async => true;
}

class _Banknote implements BanknoteRecognizerContract {
  int calls = 0;
  bool disposed = false;
  @override
  Future<Either<BanknoteFailure, List<BanknoteDetection>>> recognize(
    CameraFrame frame,
  ) async {
    calls++;
    return const Right([]);
  }

  @override
  void dispose() => disposed = true;
}

void main() {
  test('one camera session routes only the current mode consumer', () async {
    final driver = FakeCameraDriverAdapter();
    final money = _Banknote();
    final objects = FakeObjectDetector();
    final speech = FakeSpeechCoordinator();
    final container = ProviderContainer(
      overrides: [
        cameraDriverProvider.overrideWithValue(driver),
        cameraPermissionProvider.overrideWithValue(_Permission()),
        cameraDetectionEnabledProvider.overrideWithValue(true),
        banknoteRecognizerFactoryProvider.overrideWithValue(() => money),
        objectDetectorProvider.overrideWithValue(objects),
        speechCoordinatorProvider.overrideWithValue(speech),
      ],
    );
    final subscription = container.listen(cameraSessionProvider, (_, _) {});
    final camera = container.read(cameraSessionProvider)!;
    final assistance = container.read(assistanceNotifierProvider.notifier);
    try {
      assistance.selectMode(AssistanceMode.banknoteRecognition);
      await camera.startSession();
      final id = camera.currentSessionId;
      driver.emitSyntheticFrame();
      await Future<void>.delayed(Duration.zero);
      expect(money.calls, 1);
      expect(objects.receivedFrames, isEmpty);
      assistance.selectMode(AssistanceMode.objectRecognition);
      driver.emitSyntheticFrame();
      await Future<void>.delayed(Duration.zero);
      expect(money.calls, 1);
      expect(money.disposed, true);
      expect(objects.receivedFrames, hasLength(1));
      expect(identical(container.read(cameraSessionProvider), camera), true);
      expect(camera.currentSessionId, id);
      assistance.selectMode(AssistanceMode.textReading);
      driver.emitSyntheticFrame();
      await Future<void>.delayed(Duration.zero);
      expect(money.calls, 1);
      expect(objects.receivedFrames, hasLength(1));
    } finally {
      await camera.dispose();
      subscription.close();
      container.dispose();
      speech.dispose();
    }
  });
}
