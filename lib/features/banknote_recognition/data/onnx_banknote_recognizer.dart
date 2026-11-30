import 'dart:async';

import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';

import '../../../shared/assistance_contracts/frame_session_contract.dart';
import '../../../shared/assistance_contracts/object_detection_contract.dart';
import '../domain/banknote_recognition.dart';

/// Evaluation adapter. The caller retains frame ownership and session validity.
final class OnnxBanknoteRecognizer implements BanknoteRecognizerContract {
  OnnxBanknoteRecognizer({
    MethodChannel channel = const MethodChannel('seemate/banknote'),
    this.confidenceThreshold = 0.70,
  }) : _channel = channel {
    if (!confidenceThreshold.isFinite ||
        confidenceThreshold < 0 ||
        confidenceThreshold > 1) {
      throw ArgumentError.value(confidenceThreshold, 'confidenceThreshold');
    }
  }

  final MethodChannel _channel;
  final double confidenceThreshold;
  bool _disposed = false;
  bool _busy = false;

  @override
  Future<Either<BanknoteFailure, List<BanknoteDetection>>> recognize(
    CameraFrame frame,
  ) async {
    if (_disposed) return const Left(BanknoteFailure.disposed);
    if (_busy) return const Left(BanknoteFailure.busy);
    if (frame.isReleased ||
        frame.format != FrameFormat.yuv420 ||
        frame.planes.length != 3 ||
        frame.width <= 0 ||
        frame.height <= 0 ||
        frame.width.isOdd ||
        frame.height.isOdd ||
        !const [0, 90, 180, 270].contains(frame.rotationDegrees)) {
      return const Left(BanknoteFailure.unsupportedInput);
    }
    _busy = true;
    try {
      final output = await _channel.invokeMethod<Object?>('detect', {
        'width': frame.width,
        'height': frame.height,
        'rotation': frame.rotationDegrees,
        'confidenceThreshold': confidenceThreshold,
        'planes': [
          for (final plane in frame.planes)
            {
              'bytes': plane.bytes,
              'rowStride': plane.bytesPerRow,
              'pixelStride': plane.bytesPerPixel,
            },
        ],
      });
      if (_disposed) return const Left(BanknoteFailure.disposed);
      if (output is! List<Object?> || output.length > 300) {
        return const Left(BanknoteFailure.inference);
      }
      final detections = <BanknoteDetection>[];
      for (final value in output) {
        final detection = _parse(value);
        // A malformed native result must not turn into a confident single note.
        if (detection == null) return const Left(BanknoteFailure.inference);
        if (detection.confidence >= confidenceThreshold) {
          detections.add(detection);
        }
      }
      return Right(List.unmodifiable(detections));
    } on PlatformException catch (error) {
      return Left(
        _disposed
            ? BanknoteFailure.disposed
            : switch (error.code) {
                'model_unavailable' => BanknoteFailure.missingModel,
                'model_init_failed' => BanknoteFailure.initialization,
                'unsupported_input' => BanknoteFailure.unsupportedInput,
                'busy' => BanknoteFailure.busy,
                'disposed' => BanknoteFailure.disposed,
                _ => BanknoteFailure.inference,
              },
      );
    } on MissingPluginException {
      return Left(
        _disposed ? BanknoteFailure.disposed : BanknoteFailure.missingModel,
      );
    } finally {
      _busy = false;
    }
  }

  BanknoteDetection? _parse(Object? value) {
    if (value is! Map<Object?, Object?>) return null;
    final denomination = value['denomination'];
    final score = value['confidence'];
    if (denomination is! int ||
        score is! num ||
        !score.isFinite ||
        score < 0 ||
        score > 1) {
      return null;
    }
    final key = BanknoteDenomination.fromVnd(denomination);
    if (key == null) return null;
    final coordinates = <double>[];
    for (final name in ['left', 'top', 'right', 'bottom']) {
      final coordinate = value[name];
      if (coordinate is! num ||
          !coordinate.isFinite ||
          coordinate < 0 ||
          coordinate > 1) {
        return null;
      }
      coordinates.add(coordinate.toDouble());
    }
    final [left, top, right, bottom] = coordinates;
    if (left >= right || top >= bottom) return null;
    return BanknoteDetection(
      denomination: key,
      confidence: score.toDouble(),
      boundingBox: BoundingBox(
        left: left,
        top: top,
        width: right - left,
        height: bottom - top,
      ),
    );
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_releaseNative());
  }

  Future<void> _releaseNative() async {
    try {
      await _channel.invokeMethod<void>('dispose');
    } on PlatformException {
      // Session invalidation already prevents publication of old results.
    } on MissingPluginException {
      // Non-Android hosts have no native session to release.
    }
  }
}
