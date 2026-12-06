import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../../core/camera/camera_session_controller.dart';
import '../../../shared/assistance_contracts/frame_session_contract.dart';
import '../domain/online_detection.dart';

typedef _ImageInput = ({
  int width,
  int height,
  int rotation,
  List<FramePlane> planes,
});

typedef OnlineJpegCapture =
    Future<CapturedJpeg?> Function({required bool Function() isCurrent});

final onlineJpegCaptureProvider = Provider.autoDispose
    .family<OnlineJpegCapture, CameraSessionController>(
      (_, camera) => OnlineImageCapture(camera).captureJpeg,
    );

/// Captures a fresh image through the existing camera owner for a single request.
final class OnlineImageCapture {
  OnlineImageCapture(this._camera);

  final CameraSessionController _camera;
  bool _busy = false;

  /// The caller supplies its mode/request guard. A stale image is discarded
  /// even when encoding already started before cancellation.
  Future<Uint8List?> capture({required bool Function() isCurrent}) async =>
      (await captureJpeg(isCurrent: isCurrent))?.bytes;

  Future<CapturedJpeg?> captureJpeg({
    required bool Function() isCurrent,
  }) async {
    if (_busy || !isCurrent()) return null;
    _busy = true;
    final generation = _camera.captureGeneration;
    bool isValid() =>
        !_camera.isDisposed &&
        generation == _camera.captureGeneration &&
        isCurrent();

    CameraFrame? frame;
    try {
      frame = await _camera.captureCurrentFrame();
      final captured = frame;
      if (captured == null || !isValid()) return null;
      if (captured.format != FrameFormat.yuv420) {
        throw const FormatException('Expected Android YUV420');
      }
      final jpeg = await compute(_encode, (
        width: captured.width,
        height: captured.height,
        rotation: captured.rotationDegrees,
        planes: captured.planes,
      ));
      return isValid() ? (bytes: jpeg, timestamp: captured.timestamp) : null;
    } finally {
      frame?.release();
      _busy = false;
    }
  }
}

Uint8List _encode(_ImageInput input) {
  final (:width, :height, :rotation, :planes) = input;
  if (width < 1 ||
      height < 1 ||
      width > 4096 ||
      height > 4096 ||
      rotation % 90 != 0 ||
      planes.length != 3) {
    throw const FormatException('Invalid frame geometry');
  }
  final chromaWidth = (width + 1) ~/ 2;
  final chromaHeight = (height + 1) ~/ 2;
  _validatePlane(planes[0], width, height);
  _validatePlane(planes[1], chromaWidth, chromaHeight);
  _validatePlane(planes[2], chromaWidth, chromaHeight);

  // Sample the planes at the final resolution to bound RGB allocations.
  final scale = math.min(1.0, 1280 / math.max(width, height));
  final image = img.Image(
    width: math.max(1, (width * scale).round()),
    height: math.max(1, (height * scale).round()),
  );
  for (final pixel in image) {
    final x = pixel.x * width ~/ image.width;
    final y = pixel.y * height ~/ image.height;
    final luma = math.max(0, _sample(planes[0], x, y) - 16);
    final u = _sample(planes[1], x ~/ 2, y ~/ 2) - 128;
    final v = _sample(planes[2], x ~/ 2, y ~/ 2) - 128;
    pixel
      ..r = _channel(298 * luma + 409 * v)
      ..g = _channel(298 * luma - 100 * u - 208 * v)
      ..b = _channel(298 * luma + 516 * u);
  }
  final upright = rotation % 360 == 0
      ? image
      : img.copyRotate(image, angle: rotation % 360);
  final jpeg = img.encodeJpg(upright, quality: 80);
  if (jpeg.length > 2 * 1024 * 1024) {
    throw const FormatException('JPEG exceeds upload limit');
  }
  return jpeg;
}

void _validatePlane(FramePlane plane, int width, int height) {
  final step = plane.bytesPerPixel ?? 1;
  final rowLength = (width - 1) * step + 1;
  if (step < 1 ||
      plane.bytesPerRow < rowLength ||
      plane.bytes.length < (height - 1) * plane.bytesPerRow + rowLength) {
    throw const FormatException('Invalid YUV plane strides');
  }
}

int _sample(FramePlane plane, int x, int y) =>
    plane.bytes[y * plane.bytesPerRow + x * (plane.bytesPerPixel ?? 1)];

int _channel(int value) => ((value + 128) >> 8).clamp(0, 255);
