import 'package:flutter_agentic_starter/features/banknote_recognition/domain/banknote_recognition.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/domain/banknote_stability.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/object_detection_contract.dart';
import 'package:flutter_test/flutter_test.dart';

const note = BanknoteDetection(
  denomination: BanknoteDenomination.vnd50000,
  confidence: 0.9,
  boundingBox: BoundingBox(left: 0.1, top: 0.2, width: 0.6, height: 0.3),
);
const otherNote = BanknoteDetection(
  denomination: BanknoteDenomination.vnd20000,
  confidence: 0.9,
  boundingBox: BoundingBox(left: 0.1, top: 0.2, width: 0.6, height: 0.3),
);

void main() {
  late BanknoteStability tracker;
  late BanknoteFrameContext context;
  final origin = DateTime.utc(2026, 11, 30);
  var frameNumber = 0;
  BanknoteRecognition observe(
    int ms,
    List<BanknoteDetection> detections, {
    String? id,
  }) => tracker.update(
    detections,
    timestamp: origin.add(Duration(milliseconds: ms)),
    frameId: id ?? '${frameNumber++}',
    context: context,
  );

  setUp(() {
    tracker = BanknoteStability();
    frameNumber = 0;
    context = (
      cameraSessionId: 'camera',
      rotationDegrees: 0,
      width: 640,
      height: 480,
      requestSession: Object(),
    );
  });

  test(
    'denomination parses values, never treats model class IDs as values',
    () {
      expect(BanknoteDenomination.values.length, 9);
      for (final value in BanknoteDenomination.values) {
        expect(BanknoteDenomination.fromVnd(value.vndValue), value);
      }
      expect(BanknoteDenomination.fromVnd(0), isNull);
      expect(BanknoteDenomination.fromVnd(500), isNull);
      expect(BanknoteDenomination.fromVnd(3), isNull);
    },
  );

  test('requires three observations before announcing a continuous note', () {
    expect(observe(0, [note]).status, BanknoteStatus.stabilizing);
    expect(observe(250, [note]).status, BanknoteStatus.stabilizing);
    final stable = observe(500, [note]);
    expect(stable.status, BanknoteStatus.recognized);
    expect(stable.detection, note);
    expect(stable.announcement, BanknoteAnnouncement.denomination);
    expect(observe(750, [note]).announcement, BanknoteAnnouncement.none);
    expect(observe(1000, [note]).status, BanknoteStatus.recognized);
    expect(observe(1250, [note]).announcement, BanknoteAnnouncement.none);
  });

  test(
    'automatically repeats only on a fresh stable frame after two seconds',
    () {
      observe(0, [note]);
      observe(250, [note]);
      expect(
        observe(500, [note]).announcement,
        BanknoteAnnouncement.denomination,
      );
      for (var time = 750; time < 2500; time += 250) {
        expect(observe(time, [note]).announcement, BanknoteAnnouncement.none);
      }
      expect(
        observe(2500, [note]).announcement,
        BanknoteAnnouncement.denomination,
      );
      expect(observe(2500, [note]).announcement, BanknoteAnnouncement.none);
      expect(observe(2750, []).announcement, BanknoteAnnouncement.none);
      // Elapsed wall time alone cannot announce a stale detection.
      expect(observe(5000, [note]).status, BanknoteStatus.stabilizing);
      expect(observe(5250, [note]).announcement, BanknoteAnnouncement.none);
      expect(
        observe(5500, [note]).announcement,
        BanknoteAnnouncement.denomination,
      );
      tracker.pause();
      expect(observe(8000, [note]).announcement, BanknoteAnnouncement.none);
    },
  );

  test('automatic repeat interval is configurable and must be positive', () {
    expect(
      () => BanknoteStability(
        config: const BanknoteStabilityConfig(
          automaticRepeatInterval: Duration.zero,
        ),
      ),
      throwsArgumentError,
    );
    tracker = BanknoteStability(
      config: const BanknoteStabilityConfig(
        automaticRepeatInterval: Duration(seconds: 1),
      ),
    );
    observe(0, [note]);
    observe(250, [note]);
    observe(500, [note]);
    observe(750, [note]);
    observe(1000, [note]);
    expect(observe(1250, [note]).announcement, BanknoteAnnouncement.none);
    expect(
      observe(1500, [note]).announcement,
      BanknoteAnnouncement.denomination,
    );
  });

  test('repeated frame IDs and old timestamps do not build evidence', () {
    observe(0, [note], id: 'a');
    expect(observe(250, [note], id: 'a').status, BanknoteStatus.stabilizing);
    observe(250, [note], id: 'b');
    expect(observe(100, [note], id: 'c').status, BanknoteStatus.stabilizing);
    expect(observe(500, [note]).status, BanknoteStatus.recognized);
  });

  test(
    'unknown and invalid detections interrupt evidence and repeat validity',
    () {
      observe(0, [note]);
      observe(250, [note]);
      expect(observe(500, []).status, BanknoteStatus.noNote);
      expect(observe(750, [note]).status, BanknoteStatus.stabilizing);
      expect(
        tracker.repeat(origin.add(const Duration(milliseconds: 800))),
        isNull,
      );
      const invalid = BanknoteDetection(
        denomination: BanknoteDenomination.vnd50000,
        confidence: double.nan,
        boundingBox: BoundingBox(left: 0, top: 0, width: 0.2, height: 0.2),
      );
      expect(observe(1000, [invalid]).status, BanknoteStatus.noNote);
    },
  );

  test('multiple notes reset evidence and never pick a largest winner', () {
    observe(0, [note]);
    observe(250, [note]);
    final multiple = observe(500, [note, otherNote]);
    expect(multiple.status, BanknoteStatus.multipleNotes);
    expect(multiple.detection, isNull);
    expect(multiple.announcement, BanknoteAnnouncement.multipleNotes);
    expect(
      observe(750, [note, otherNote]).announcement,
      BanknoteAnnouncement.none,
    );
    expect(observe(1000, [note]).status, BanknoteStatus.stabilizing);
    expect(
      tracker.repeat(origin.add(const Duration(milliseconds: 1000))),
      isNull,
    );
  });

  test('a new denomination needs fresh evidence before announcing', () {
    observe(0, [note]);
    observe(250, [note]);
    observe(500, [note]);
    expect(observe(750, [otherNote]).status, BanknoteStatus.stabilizing);
    observe(1000, [otherNote]);
    final changed = observe(1250, [otherNote]);
    expect(changed.detection, otherNote);
    expect(changed.announcement, BanknoteAnnouncement.denomination);
  });

  test(
    'large movement, long frame gaps and expired windows reset evidence',
    () {
      observe(0, [note]);
      observe(250, [note]);
      expect(observe(1250, [note]).status, BanknoteStatus.stabilizing);
      const moved = BanknoteDetection(
        denomination: BanknoteDenomination.vnd50000,
        confidence: 0.9,
        boundingBox: BoundingBox(left: 0.8, top: 0.2, width: 0.1, height: 0.3),
      );
      expect(observe(1500, [moved]).status, BanknoteStatus.stabilizing);
      tracker = BanknoteStability(
        config: const BanknoteStabilityConfig(
          observationWindow: Duration(milliseconds: 400),
        ),
      );
      observe(0, [note]);
      observe(250, [note]);
      expect(observe(500, [note]).status, BanknoteStatus.stabilizing);
    },
  );

  test(
    'brief absence suppresses repeats; sustained absence starts a new presence',
    () {
      observe(0, [note]);
      observe(250, [note]);
      observe(500, [note]);
      observe(750, []);
      observe(1000, [note]);
      observe(1250, [note]);
      expect(observe(1500, [note]).announcement, BanknoteAnnouncement.none);
      observe(1750, []);
      observe(2250, []);
      observe(2750, []);
      observe(3000, [note]);
      observe(3250, [note]);
      expect(
        observe(3500, [note]).announcement,
        BanknoteAnnouncement.denomination,
      );
    },
  );

  test('repeat is valid only for a current fresh recognition', () {
    observe(0, [note]);
    observe(250, [note]);
    observe(500, [note]);
    expect(tracker.repeat(origin.add(const Duration(milliseconds: 600))), note);
    expect(
      tracker.repeat(origin.add(const Duration(milliseconds: 2001))),
      isNull,
    );
    observe(750, [note, otherNote]);
    expect(
      tracker.repeat(origin.add(const Duration(milliseconds: 800))),
      isNull,
    );
  });

  test(
    'pause, resume, session and rotation changes discard all old evidence',
    () {
      observe(0, [note]);
      observe(250, [note]);
      observe(500, [note]);
      tracker.pause();
      expect(observe(750, [note]).status, BanknoteStatus.paused);
      expect(
        tracker.repeat(origin.add(const Duration(milliseconds: 750))),
        isNull,
      );
      tracker.resume();
      expect(observe(1000, [note]).status, BanknoteStatus.stabilizing);
      observe(1250, [note]);
      context = (
        cameraSessionId: 'camera',
        rotationDegrees: 90,
        width: 640,
        height: 480,
        requestSession: context.requestSession,
      );
      expect(observe(1500, [note]).status, BanknoteStatus.stabilizing);
      observe(1750, [note]);
      context = (
        cameraSessionId: 'new',
        rotationDegrees: 90,
        width: 640,
        height: 480,
        requestSession: Object(),
      );
      expect(observe(2000, [note]).status, BanknoteStatus.stabilizing);
    },
  );
}
