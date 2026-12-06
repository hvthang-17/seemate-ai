import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_agentic_starter/core/camera/camera_session_controller.dart';
import 'package:flutter_agentic_starter/core/permissions/permission_service.dart';
import 'package:flutter_agentic_starter/features/assistance/domain/models/assistance_state.dart';
import 'package:flutter_agentic_starter/features/assistance/presentation/assistance_providers.dart';
import 'package:flutter_agentic_starter/features/online_detection/domain/online_detection.dart';
import 'package:flutter_agentic_starter/features/online_detection/presentation/online_detection_provider.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/object_detection_contract.dart';
import 'package:flutter_agentic_starter/features/online_detection/presentation/online_policy.dart';
import 'package:flutter_agentic_starter/features/settings/presentation/assistance_preferences_provider.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart'
    show AssistancePreferences, FakeAssistancePreferencesRepository;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Network implements OnlineNetworkMonitor {
  OnlineNetwork value = OnlineNetwork.wifi;
  final events = StreamController<OnlineNetwork>.broadcast();

  @override
  Future<OnlineNetwork> current() async => value;

  @override
  Stream<OnlineNetwork> get changes => events.stream;

  void change(OnlineNetwork next) {
    value = next;
    events.add(next);
  }
}

class _Call {
  _Call(this.request, this.cancelled, this.onSent);
  final OnlineRequest request;
  final Future<void> cancelled;
  final void Function() onSent;
  final result = Completer<OnlineResult>();
}

class _Repository implements OnlineDetectionRepository {
  final calls = <_Call>[];

  @override
  Future<OnlineResult> detect(
    OnlineRequest request,
    CapturedJpeg image, {
    required Future<void> cancelled,
    required void Function() onSent,
  }) {
    final call = _Call(request, cancelled, onSent);
    calls.add(call);
    return call.result.future;
  }
}

class _Granted implements PermissionService {
  @override
  Future<AppPermissionStatus> check(AppPermission permission) async =>
      AppPermissionStatus.granted;

  @override
  Future<AppPermissionStatus> request(AppPermission permission) =>
      check(permission);

  @override
  Future<bool> openSettings() async => true;
}

void main() {
  final jpeg = (
    bytes: Uint8List.fromList([255, 216]),
    timestamp: DateTime.utc(2026),
  );
  const result = (status: OnlineStatus.uncertain, objects: <OnlineObject>[]);
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  ProviderContainer makeContainer(
    _Repository repository, {
    _Network? network,
    FakeAssistancePreferencesRepository? preferences,
  }) {
    final monitor = network ?? _Network();
    addTearDown(monitor.events.close);
    return ProviderContainer(
      overrides: [
        onlineDetectionRepositoryProvider.overrideWithValue(repository),
        onlineNetworkMonitorProvider.overrideWithValue(monitor),
        preferencesRepoProvider.overrideWithValue(
          preferences ??
              FakeAssistancePreferencesRepository(
                initialPreferences: const AssistancePreferences(
                  onlineEnabled: true,
                ),
              ),
        ),
      ],
    );
  }

  test(
    'blocks duplicate work and rejects old results after target changes',
    () async {
      final repository = _Repository();
      final container = makeContainer(repository);
      addTearDown(container.dispose);
      final notifier = container.read(onlineDetectionProvider.notifier);
      var stopped = 0;
      Future<void> find(String name) => notifier.start(
        task: OnlineTask.find,
        target: name,
        maySend: () => true,
        capture: (_) async => jpeg,
        cancelCapture: () => stopped++,
      );
      final first = find('chìa khóa');
      await settle();
      await find('chìa khóa');
      expect(repository.calls, hasLength(1));
      notifier.cancel();
      await repository.calls.first.cancelled;
      expect(stopped, 1);
      final second = find('ví');
      await settle();
      expect(repository.calls, hasLength(2));
      repository.calls.last.onSent();
      expect(
        container.read(onlineDetectionProvider).phase,
        OnlinePhase.waiting,
      );
      repository.calls.last.result.complete(result);
      await second;
      repository.calls.first.onSent();
      repository.calls.first.result.complete(result);
      await first;
      final state = container.read(onlineDetectionProvider);
      expect(state.phase, OnlinePhase.completed);
      expect(state.request?.target, 'ví');
      expect(state.frameTimestamp, jpeg.timestamp);
    },
  );

  test('checks consent before capture and again before upload', () async {
    final repository = _Repository();
    final container = makeContainer(repository);
    addTearDown(container.dispose);
    final notifier = container.read(onlineDetectionProvider.notifier);
    var allowed = false;
    var captures = 0;
    Future<void> start() => notifier.start(
      task: OnlineTask.analyze,
      maySend: () => allowed,
      capture: (_) async {
        captures++;
        allowed = false;
        return jpeg;
      },
      cancelCapture: () {},
    );
    await start();
    expect(captures, 0);
    expect(
      container.read(onlineDetectionProvider).failure,
      OnlineFailure.notAllowed,
    );
    allowed = true;
    await start();
    expect(captures, 1);
    expect(repository.calls, isEmpty);
    expect(
      container.read(onlineDetectionProvider).phase,
      OnlinePhase.cancelled,
    );
  });

  test(
    'disposing provider cancels transport and ignores late response',
    () async {
      final repository = _Repository();
      final container = makeContainer(repository);
      final pending = container
          .read(onlineDetectionProvider.notifier)
          .start(
            task: OnlineTask.analyze,
            maySend: () => true,
            capture: (_) async => jpeg,
            cancelCapture: () {},
          );
      await settle();
      container.dispose();
      await repository.calls.single.cancelled;
      repository.calls.single.result.complete(result);
      await pending;
    },
  );

  test(
    'assistance mode, target, mic and background cancel pending capture',
    () async {
      final repository = _Repository();
      final container = makeContainer(repository);
      addTearDown(container.dispose);
      final camera = CameraSessionController(
        permissionService: _Granted(),
        onFrame: (_) async {},
      );
      addTearDown(camera.dispose);
      await camera.startSession();
      final notifier = container.read(assistanceNotifierProvider.notifier);
      for (final invalidate in <FutureOr<void> Function()>[
        () => notifier.selectMode(AssistanceMode.objectRecognition),
        () => notifier.setTargetObject(ObjectKey.chair),
        notifier.pauseForMicrophone,
        notifier.suspendFeedback,
      ]) {
        final pending = notifier.startOnlineDetection(
          camera: camera,
          task: OnlineTask.analyze,
          maySend: () => true,
        );
        await settle();
        expect(
          container.read(onlineDetectionProvider).phase,
          OnlinePhase.capturing,
        );
        await invalidate();
        await pending;
        expect(
          container.read(onlineDetectionProvider).phase,
          OnlinePhase.cancelled,
        );
      }
      expect(repository.calls, isEmpty);
    },
  );

  test('disabled consent and unvalidated Wi-Fi block capture', () async {
    final repository = _Repository();
    final network = _Network()..value = OnlineNetwork.wifiNoInternet;
    final preferences = FakeAssistancePreferencesRepository();
    final container = makeContainer(
      repository,
      network: network,
      preferences: preferences,
    );
    addTearDown(container.dispose);
    final notifier = container.read(onlineDetectionProvider.notifier);
    Future<void> start() => notifier.start(
      task: OnlineTask.analyze,
      maySend: () => true,
      capture: (_) async =>
          fail('Consent and network must be checked before capture'),
      cancelCapture: () {},
    );
    await start();
    expect(
      container.read(onlineDetectionProvider).failure,
      OnlineFailure.notAllowed,
    );
    await container
        .read(assistancePreferencesProvider.notifier)
        .saveOnlinePolicy(enabled: true);
    await start();
    expect(
      container.read(onlineDetectionProvider).failure,
      OnlineFailure.wifiNoInternet,
    );
    expect(repository.calls, isEmpty);
  });

  for (final revokeConsent in [false, true]) {
    test(
      'cancels upload when ${revokeConsent ? 'consent is revoked' : 'Wi-Fi switches to mobile'}',
      () async {
        final repository = _Repository();
        final network = _Network();
        final container = makeContainer(repository, network: network);
        addTearDown(container.dispose);
        final notifier = container.read(onlineDetectionProvider.notifier);
        final pending = notifier.start(
          task: OnlineTask.analyze,
          maySend: () => true,
          capture: (_) async => jpeg,
          cancelCapture: () {},
        );
        await settle();
        final call = repository.calls.single;
        if (revokeConsent) {
          await container
              .read(assistancePreferencesProvider.notifier)
              .saveOnlinePolicy(enabled: false);
        } else {
          network.change(OnlineNetwork.other);
        }
        await call.cancelled;
        call.result.complete(result);
        await pending;
        expect(
          container.read(onlineDetectionProvider).failure,
          revokeConsent ? OnlineFailure.notAllowed : OnlineFailure.wifiRequired,
        );
        network.change(OnlineNetwork.wifi);
        await settle();
        expect(repository.calls, hasLength(1));
      },
    );
  }

  test(
    'fresh network query before upload blocks an interface change during capture',
    () async {
      final repository = _Repository();
      final network = _Network();
      final container = makeContainer(repository, network: network);
      addTearDown(container.dispose);
      await container
          .read(onlineDetectionProvider.notifier)
          .start(
            task: OnlineTask.analyze,
            maySend: () => true,
            capture: (_) async {
              network.value = OnlineNetwork.other;
              return jpeg;
            },
            cancelCapture: () {},
          );
      expect(repository.calls, isEmpty);
      expect(
        container.read(onlineDetectionProvider).failure,
        OnlineFailure.wifiRequired,
      );
    },
  );
}
