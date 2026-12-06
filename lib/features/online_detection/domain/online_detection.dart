import 'dart:typed_data';

enum OnlineTask { analyze, find }

enum OnlineStatus { recognized, uncertain, notFoundInFrame }

enum OnlinePosition { left, center, right, unknown }

enum OnlineFailure {
  unavailable,
  notAllowed,
  capture,
  timeout,
  quota,
  busy,
  network,
  wifiRequired,
  wifiNoInternet,
  serverUnreachable,
  invalidImage,
  invalidResponse,
  upstream,
  cancelled,
}

final class OnlineDetectionException implements Exception {
  const OnlineDetectionException(this.failure);
  final OnlineFailure failure;
}

final class OnlineRequest {
  OnlineRequest.analyze(this.id) : task = OnlineTask.analyze, target = null;

  OnlineRequest.find(this.id, String name)
    : task = OnlineTask.find,
      target = name.trim() {
    if (target!.isEmpty ||
        target!.runes.length > 80 ||
        RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(target!)) {
      throw ArgumentError('Invalid search target');
    }
  }

  final String id;
  final OnlineTask task;
  final String? target;
}

typedef CapturedJpeg = ({Uint8List bytes, DateTime timestamp});
typedef OnlineObject = ({String name, OnlinePosition position});
typedef OnlineResult = ({OnlineStatus status, List<OnlineObject> objects});

abstract interface class OnlineDetectionRepository {
  Future<OnlineResult> detect(
    OnlineRequest request,
    CapturedJpeg image, {
    required Future<void> cancelled,
    required void Function() onSent,
  });
}
