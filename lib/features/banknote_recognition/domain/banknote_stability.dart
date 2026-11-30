import 'dart:math' as math;

import '../../../shared/assistance_contracts/object_detection_contract.dart';
import 'banknote_recognition.dart';

/// Pilot settings; confidence and timing require device/dataset validation.
final class BanknoteStabilityConfig {
  const BanknoteStabilityConfig({
    this.minimumConfidence = 0.70,
    this.requiredObservations = 3,
    this.observationWindow = const Duration(milliseconds: 1500),
    this.maximumObservationGap = const Duration(milliseconds: 750),
    this.absenceResetInterval = const Duration(seconds: 1),
    this.repeatFreshness = const Duration(milliseconds: 1500),
    this.automaticRepeatInterval = const Duration(seconds: 2),
    this.minimumOverlap = 0.50,
  }) : assert(minimumConfidence >= 0 && minimumConfidence <= 1),
       assert(requiredObservations > 0),
       assert(minimumOverlap > 0 && minimumOverlap <= 1);

  final double minimumConfidence;
  final int requiredObservations;
  final Duration observationWindow;
  final Duration maximumObservationGap;
  final Duration absenceResetInterval;
  final Duration repeatFreshness;
  final Duration automaticRepeatInterval;
  final double minimumOverlap;
}

/// Single-note temporal evidence and announcements; never counts physical notes.
final class BanknoteStability {
  BanknoteStability({this.config = const BanknoteStabilityConfig()}) {
    if (config.observationWindow <= Duration.zero ||
        config.maximumObservationGap <= Duration.zero ||
        config.absenceResetInterval <= Duration.zero ||
        config.repeatFreshness <= Duration.zero ||
        config.automaticRepeatInterval <= Duration.zero) {
      throw ArgumentError('Banknote timing intervals must be positive');
    }
  }
  final BanknoteStabilityConfig config;
  BanknoteFrameContext? _context;
  String? _frameId;
  DateTime? _lastObservation;
  DateTime? _candidateSince;
  DateTime? _absentSince;
  BanknoteDetection? _candidate;
  BanknoteDenomination? _announced;
  DateTime? _lastAnnouncement;
  var _hits = 0;
  var _paused = false;
  var _multipleAnnounced = false;
  var _current = const BanknoteRecognition(BanknoteStatus.noNote);

  void reset() {
    _context = null;
    _frameId = null;
    _lastObservation = null;
    _candidateSince = null;
    _absentSince = null;
    _candidate = null;
    _announced = null;
    _lastAnnouncement = null;
    _hits = 0;
    _multipleAnnounced = false;
    _current = BanknoteRecognition(
      _paused ? BanknoteStatus.paused : BanknoteStatus.noNote,
    );
  }

  void pause() {
    _paused = true;
    reset();
  }

  /// A resumed scan starts fresh and cannot replay pre-pause evidence.
  void resume() {
    _paused = false;
    reset();
  }

  BanknoteDetection? repeat(DateTime now) {
    final observed = _lastObservation;
    if (_paused ||
        _current.status != BanknoteStatus.recognized ||
        observed == null ||
        now.isBefore(observed) ||
        now.difference(observed) > config.repeatFreshness) {
      return null;
    }
    return _current.detection;
  }

  BanknoteRecognition update(
    List<BanknoteDetection> detections, {
    required DateTime timestamp,
    required String frameId,
    required BanknoteFrameContext context,
  }) {
    if (_paused) return const BanknoteRecognition(BanknoteStatus.paused);
    if (_context != context) {
      reset();
      _context = context;
    }
    final previousTime = _lastObservation;
    if (_frameId == frameId ||
        (previousTime != null && !timestamp.isAfter(previousTime))) {
      return BanknoteRecognition(
        _current.status,
        detection: _current.detection,
      );
    }
    if (previousTime != null &&
        timestamp.difference(previousTime) > config.maximumObservationGap) {
      _clearCandidate();
    }
    _frameId = frameId;
    _lastObservation = timestamp;
    final qualifying = detections
        .where(
          (d) =>
              d.confidence.isFinite &&
              d.confidence >= config.minimumConfidence &&
              d.confidence <= 1 &&
              _validBox(d.boundingBox),
        )
        .toList(growable: false);
    if (qualifying.isEmpty) {
      _clearCandidate();
      _absentSince ??= timestamp;
      if (timestamp.difference(_absentSince!) >= config.absenceResetInterval) {
        _announced = null;
        _multipleAnnounced = false;
      }
      return _current = const BanknoteRecognition(BanknoteStatus.noNote);
    }
    if (_absentSince != null &&
        timestamp.difference(_absentSince!) >= config.absenceResetInterval) {
      _announced = null;
      _multipleAnnounced = false;
    }
    _absentSince = null;
    if (qualifying.length != 1) {
      _clearCandidate();
      final announce = !_multipleAnnounced;
      _multipleAnnounced = true;
      return _current = BanknoteRecognition(
        BanknoteStatus.multipleNotes,
        announcement: announce
            ? BanknoteAnnouncement.multipleNotes
            : BanknoteAnnouncement.none,
      );
    }
    _multipleAnnounced = false;
    final next = qualifying.single;
    if (_candidate?.denomination != next.denomination ||
        _candidateSince == null ||
        timestamp.difference(_candidateSince!) > config.observationWindow ||
        _iou(_candidate!.boundingBox, next.boundingBox) <
            config.minimumOverlap) {
      _candidateSince = timestamp;
      _hits = 1;
    } else {
      _hits++;
    }
    _candidate = next;
    if (_hits < config.requiredObservations) {
      return _current = const BanknoteRecognition(BanknoteStatus.stabilizing);
    }
    // Keep a rolling evidence window after establishing a continuous track.
    _hits = config.requiredObservations;
    _candidateSince = timestamp;
    final announce =
        _announced != next.denomination ||
        _lastAnnouncement == null ||
        timestamp.difference(_lastAnnouncement!) >=
            config.automaticRepeatInterval;
    _announced = next.denomination;
    if (announce) _lastAnnouncement = timestamp;
    return _current = BanknoteRecognition(
      BanknoteStatus.recognized,
      detection: next,
      announcement: announce
          ? BanknoteAnnouncement.denomination
          : BanknoteAnnouncement.none,
    );
  }

  void _clearCandidate() {
    _candidate = null;
    _candidateSince = null;
    _hits = 0;
  }

  static bool _validBox(BoundingBox box) =>
      [box.left, box.top, box.width, box.height].every((v) => v.isFinite) &&
      box.left >= 0 &&
      box.top >= 0 &&
      box.width > 0 &&
      box.height > 0 &&
      box.right <= 1 &&
      box.bottom <= 1;

  static double _iou(BoundingBox a, BoundingBox b) {
    final width = math.min(a.right, b.right) - math.max(a.left, b.left);
    final height = math.min(a.bottom, b.bottom) - math.max(a.top, b.top);
    if (width <= 0 || height <= 0) return 0;
    final intersection = width * height;
    return intersection /
        (a.width * a.height + b.width * b.height - intersection);
  }
}
