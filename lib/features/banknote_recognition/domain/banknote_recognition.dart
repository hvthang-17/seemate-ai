import 'package:fpdart/fpdart.dart';

import '../../../shared/assistance_contracts/frame_session_contract.dart';
import '../../../shared/assistance_contracts/object_detection_contract.dart';

/// Supported denominations, independent of any model's class-index order.
enum BanknoteDenomination {
  vnd1000(1000),
  vnd2000(2000),
  vnd5000(5000),
  vnd10000(10000),
  vnd20000(20000),
  vnd50000(50000),
  vnd100000(100000),
  vnd200000(200000),
  vnd500000(500000);

  const BanknoteDenomination(this.vndValue);
  final int vndValue;

  /// Parse a denomination at the model boundary, never an ordinal class ID.
  static BanknoteDenomination? fromVnd(int value) {
    for (final denomination in values) {
      if (denomination.vndValue == value) return denomination;
    }
    return null;
  }
}

final class BanknoteDetection {
  const BanknoteDetection({
    required this.denomination,
    required this.confidence,
    required this.boundingBox,
  });

  final BanknoteDenomination denomination;

  /// Model score, not a calibrated probability that the denomination is right.
  final double confidence;

  /// Normalized to the upright full camera frame.
  final BoundingBox boundingBox;
}

enum BanknoteFailure {
  missingModel,
  initialization,
  inference,
  unsupportedInput,
  busy,
  disposed,
}

/// The caller owns frame release and rejects results from obsolete sessions.
abstract interface class BanknoteRecognizerContract {
  Future<Either<BanknoteFailure, List<BanknoteDetection>>> recognize(
    CameraFrame frame,
  );

  void dispose();
}

enum BanknoteStatus { noNote, stabilizing, recognized, multipleNotes, paused }

enum BanknoteAnnouncement { none, denomination, multipleNotes }

final class BanknoteRecognition {
  const BanknoteRecognition(
    this.status, {
    this.detection,
    this.announcement = BanknoteAnnouncement.none,
  });

  final BanknoteStatus status;
  final BanknoteDetection? detection;
  final BanknoteAnnouncement announcement;
}

/// Change any field to discard temporal evidence from a different image space.
typedef BanknoteFrameContext = ({
  String cameraSessionId,
  int rotationDegrees,
  int width,
  int height,
  Object requestSession,
});
