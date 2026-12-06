import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../settings/presentation/assistance_preferences_provider.dart';
import '../data/dio_online_detection_repository.dart';
import 'online_policy.dart';
import '../domain/online_detection.dart';

enum OnlinePhase {
  idle,
  preparing,
  capturing,
  uploading,
  waiting,
  completed,
  failed,
  cancelled,
}

typedef OnlineState = ({
  OnlinePhase phase,
  OnlineRequest? request,
  DateTime? frameTimestamp,
  OnlineResult? result,
  OnlineFailure? failure,
});

extension OnlineStateProgress on OnlineState {
  bool get isBusy => switch (phase) {
    OnlinePhase.preparing ||
    OnlinePhase.capturing ||
    OnlinePhase.uploading ||
    OnlinePhase.waiting => true,
    _ => false,
  };
}

final onlineDetectionRepositoryProvider = Provider<OnlineDetectionRepository?>((
  ref,
) {
  const url = String.fromEnvironment('SEEMATE_ONLINE_DETECT_URL');
  final endpoint = Uri.tryParse(url);
  if (endpoint == null || url.isEmpty) return null;
  try {
    final repository = DioOnlineDetectionRepository(endpoint);
    ref.onDispose(repository.close);
    return repository;
  } on ArgumentError {
    return null;
  }
});

final onlineDetectionProvider =
    NotifierProvider<OnlineDetectionNotifier, OnlineState>(
      OnlineDetectionNotifier.new,
    );

class OnlineDetectionNotifier extends Notifier<OnlineState> {
  _Attempt? _active;

  @override
  OnlineState build() {
    ref.onDispose(_abort);
    ref.listen(assistancePreferencesProvider, (_, _) => _checkActivePolicy());
    ref.listen(onlinePolicySavingProvider, (_, _) => _checkActivePolicy());
    ref.listen(onlineNetworkChangesProvider, (_, next) {
      if (next.isLoading) return;
      if (_active case final attempt?) {
        attempt.network = next.asData?.value ?? OnlineNetwork.offline;
        _checkActivePolicy();
      }
    });
    return (
      phase: OnlinePhase.idle,
      request: null,
      frameTimestamp: null,
      result: null,
      failure: null,
    );
  }

  void _checkActivePolicy() {
    final attempt = _active;
    if (attempt == null) return;
    final preferencesState = ref.read(assistancePreferencesProvider);
    // The network stream may emit before the initial disk read completes.
    // The preflight still waits for the saved decision before capturing.
    if (state.phase == OnlinePhase.preparing && preferencesState.isLoading) {
      return;
    }
    final preferences = preferencesState.asData?.value;
    final network = attempt.network;
    final failure =
        preferences?.onlineEnabled != true ||
            ref.read(onlinePolicySavingProvider)
        ? OnlineFailure.notAllowed
        : network == null
        ? null
        : checkOnlinePolicy(ref, network);
    if (failure != null) {
      _cancelForPolicy(failure);
    } else if (ref.read(onlineNetworkChangesProvider).hasError) {
      _cancelForPolicy(OnlineFailure.network);
    }
  }

  void _cancelForPolicy(OnlineFailure failure) {
    final request = state.request!;
    final timestamp = state.frameTimestamp;
    _abort();
    _emit(OnlinePhase.failed, request, timestamp, failure: failure);
  }

  void _abort() {
    final active = _active;
    _active = null;
    if (active == null) return;
    active.cancelled.complete();
    active.cancelCapture();
  }

  void cancel() {
    final request = state.request;
    if (request == null || state.phase == OnlinePhase.cancelled) return;
    final timestamp = state.frameTimestamp;
    _abort();
    _emit(OnlinePhase.cancelled, request, timestamp);
  }

  Future<void> start({
    required OnlineTask task,
    String? target,
    required bool Function() maySend,
    required Future<CapturedJpeg?> Function(bool Function() isCurrent) capture,
    required void Function() cancelCapture,
  }) async {
    if (_active != null &&
        state.request?.task == task &&
        state.request?.target ==
            (task == OnlineTask.find ? target?.trim() : null)) {
      return;
    }
    final id = const Uuid().v4();
    final request = switch (task) {
      OnlineTask.analyze => OnlineRequest.analyze(id),
      OnlineTask.find => OnlineRequest.find(id, target ?? ''),
    };
    if (_active != null) _abort();
    final repository = ref.read(onlineDetectionRepositoryProvider);
    if (!maySend() || repository == null) {
      _emit(
        OnlinePhase.failed,
        request,
        null,
        failure: repository == null
            ? OnlineFailure.unavailable
            : OnlineFailure.notAllowed,
      );
      return;
    }
    final attempt = _active = _Attempt(cancelCapture);
    bool isCurrent() => identical(_active, attempt) && maySend();
    DateTime? timestamp;
    _emit(OnlinePhase.preparing, request, null);
    try {
      await ref
          .read(assistancePreferencesProvider.future)
          .then<void>((_) {}, onError: (Object _) {});
      if (!isCurrent()) return;
      _checkActivePolicy();
      if (!isCurrent()) return;
      final monitor = ref.read(onlineNetworkMonitorProvider);
      final initialNetwork = await monitor.current();
      if (!isCurrent()) return;
      attempt.network = initialNetwork;
      _checkActivePolicy();
      if (!isCurrent()) return;
      _emit(OnlinePhase.capturing, request, null);
      final CapturedJpeg? jpeg;
      try {
        jpeg = await capture(isCurrent);
      } on Exception {
        throw const OnlineDetectionException(OnlineFailure.capture);
      }
      if (!isCurrent()) return;
      if (jpeg == null) {
        throw const OnlineDetectionException(OnlineFailure.capture);
      }
      timestamp = jpeg.timestamp;
      final uploadNetwork = await monitor.current();
      if (!isCurrent()) return;
      attempt.network = uploadNetwork;
      _checkActivePolicy();
      if (!isCurrent()) return;
      _emit(OnlinePhase.uploading, request, timestamp);
      if (!isCurrent()) return;
      final result = await repository.detect(
        request,
        jpeg,
        cancelled: attempt.cancelled.future,
        onSent: () {
          if (isCurrent()) _emit(OnlinePhase.waiting, request, timestamp);
        },
      );
      if (isCurrent()) {
        _emit(OnlinePhase.completed, request, timestamp, result: result);
      }
    } on OnlineDetectionException catch (error) {
      if (isCurrent()) {
        _emit(OnlinePhase.failed, request, timestamp, failure: error.failure);
      }
    } finally {
      if (identical(_active, attempt)) {
        if (!maySend()) {
          cancel();
        } else {
          _active = null;
        }
      }
    }
  }

  void _emit(
    OnlinePhase phase,
    OnlineRequest request,
    DateTime? timestamp, {
    OnlineResult? result,
    OnlineFailure? failure,
  }) {
    state = (
      phase: phase,
      request: request,
      frameTimestamp: timestamp,
      result: result,
      failure: failure,
    );
  }
}

final class _Attempt {
  _Attempt(this.cancelCapture);
  final void Function() cancelCapture;
  final cancelled = Completer<void>();
  OnlineNetwork? network;
}
