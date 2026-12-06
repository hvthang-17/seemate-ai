import 'dart:typed_data';

import 'package:flutter_agentic_starter/core/camera/camera_session_controller.dart';
import 'package:flutter_agentic_starter/core/permissions/permission_service.dart';
import 'package:flutter_agentic_starter/features/online_detection/data/online_image_capture.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/frame_session_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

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

CameraFrame _frame(
  String session, {
  int rotation = 90,
  bool malformed = false,
  void Function()? onRelease,
}) => CameraFrame(
  id: 'fixture',
  sessionId: session,
  timestamp: DateTime.now(),
  width: 4,
  height: 2,
  rotationDegrees: rotation,
  format: FrameFormat.yuv420,
  planes: [
    FramePlane(
      bytes: Uint8List.fromList([16, 16, 235, 235, 0, 16, 16, 235, 235]),
      bytesPerRow: 5,
    ),
    FramePlane(
      bytes: Uint8List.fromList(malformed ? [128] : [128, 0, 128]),
      bytesPerRow: 4,
      bytesPerPixel: 2,
    ),
    FramePlane(
      bytes: Uint8List.fromList([128, 0, 128]),
      bytesPerRow: 4,
      bytesPerPixel: 2,
    ),
  ],
  onRelease: onRelease,
);

class _Driver extends FakeCameraDriverAdapter {
  late String streamingId;

  @override
  Future<void> startFrameStream(
    String sessionId,
    void Function(CameraFrame) onFrame,
  ) {
    streamingId = sessionId;
    return super.startFrameStream(sessionId, onFrame);
  }
}

void main() {
  late _Driver driver;
  late CameraSessionController camera;
  late OnlineImageCapture capture;
  late int delivered;

  setUp(() {
    delivered = 0;
    driver = _Driver();
    camera = CameraSessionController(
      permissionService: _Granted(),
      driverAdapter: driver,
      onFrame: (_) async => delivered++,
    );
    capture = OnlineImageCapture(camera);
    addTearDown(camera.dispose);
  });

  test('takes the next valid frame and leaves inference streaming', () async {
    await camera.startSession();
    final session = camera.currentSessionId!;
    final pending = capture.capture(isCurrent: () => true);
    expect(await capture.capture(isCurrent: () => true), isNull);
    final stale = _frame('old-session');
    driver.emitSyntheticFrame(stale);
    expect(stale.isReleased, isTrue);
    var releases = 0;
    final frame = _frame(session, onRelease: () => releases++);
    driver.emitSyntheticFrame(frame);
    final jpeg = img.decodeJpg((await pending)!);
    expect((jpeg!.width, jpeg.height), (2, 4));
    expect(jpeg.getPixel(0, 0).r, lessThan(30));
    expect(jpeg.getPixel(0, 3).r, greaterThan(220));
    expect(releases, 1);
    expect(delivered, 0);
    expect(camera.currentSessionId, session);
    driver.emitSyntheticFrame(_frame(session));
    expect(delivered, 1);
  });

  test('preview capture returns to preview without leaving a stream', () async {
    await camera.startSession(analyzeFrames: false);
    final pending = capture.capture(isCurrent: () => true);
    await Future<void>.delayed(Duration.zero);
    expect(driver.isStreaming, isTrue);
    final template = _frame('template');
    final frame = CameraFrame(
      id: template.id,
      sessionId: driver.streamingId,
      timestamp: template.timestamp,
      width: template.width,
      height: template.height,
      rotationDegrees: 0,
      format: template.format,
      planes: template.planes,
    );
    driver.emitSyntheticFrame(frame);
    final jpeg = img.decodeJpg((await pending)!);
    expect((jpeg!.width, jpeg.height), (4, 2));
    expect(frame.isReleased, isTrue);
    expect(camera.status, CameraSessionStatus.previewing);
    expect(driver.isStreaming, isFalse);
  });

  test('bounds the longest edge and keeps the aspect ratio', () async {
    await camera.startSession();
    final pending = capture.capture(isCurrent: () => true);
    driver.emitSyntheticFrame(
      CameraFrame(
        id: 'large',
        sessionId: camera.currentSessionId!,
        timestamp: DateTime.now(),
        width: 1600,
        height: 800,
        rotationDegrees: 270,
        format: FrameFormat.yuv420,
        planes: [
          FramePlane(bytes: Uint8List(1600 * 800), bytesPerRow: 1600),
          for (var i = 0; i < 2; i++)
            FramePlane(bytes: Uint8List(800 * 400), bytesPerRow: 800),
        ],
      ),
    );
    final jpeg = img.decodeJpg((await pending)!);
    expect((jpeg!.width, jpeg.height), (640, 1280));
  });

  test('suspension cancels capture and releases a late frame', () async {
    await camera.startSession();
    final pending = capture.capture(isCurrent: () => true);
    final frame = _frame(camera.currentSessionId!);
    final previousListener = driver.frameListener!;
    await camera.pauseSession();
    previousListener(frame);
    expect(await pending, isNull);
    expect(frame.isReleased, isTrue);
    expect(camera.status, CameraSessionStatus.paused);
  });

  test('discards a JPEG if the request changes during encoding', () async {
    await camera.startSession();
    var checks = 0;
    final pending = capture.capture(isCurrent: () => ++checks < 3);
    final frame = _frame(camera.currentSessionId!);
    driver.emitSyntheticFrame(frame);
    expect(await pending, isNull);
    expect(frame.isReleased, isTrue);
  });

  test('releases malformed YUV even when encoding fails', () async {
    await camera.startSession();
    final pending = capture.capture(isCurrent: () => true);
    final assertion = expectLater(pending, throwsFormatException);
    final frame = _frame(camera.currentSessionId!, malformed: true);
    driver.emitSyntheticFrame(frame);
    await assertion;
    expect(frame.isReleased, isTrue);
  });
}
