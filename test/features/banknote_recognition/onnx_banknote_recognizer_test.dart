import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/data/onnx_banknote_recognizer.dart';
import 'package:flutter_agentic_starter/features/banknote_recognition/domain/banknote_recognition.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('seemate/test_banknote');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  CameraFrame validFrame() => createFakeCameraFrame(
    width: 4,
    height: 2,
    planes: [
      FramePlane(bytes: Uint8List(8), bytesPerRow: 4, bytesPerPixel: 1),
      FramePlane(bytes: Uint8List(2), bytesPerRow: 2, bytesPerPixel: 1),
      FramePlane(bytes: Uint8List(2), bytesPerRow: 2, bytesPerPixel: 1),
    ],
  );

  Map<String, Object> note(int denomination, [double score = 0.9]) => {
    'denomination': denomination,
    'confidence': score,
    'left': 0.1,
    'top': 0.2,
    'right': 0.8,
    'bottom': 0.7,
  };

  test(
    'passes borrowed strided frame and maps values, never enum ordinals',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'dispose') return null;
        final args = call.arguments as Map<Object?, Object?>;
        expect(call.method, 'detect');
        expect(args['rotation'], 90);
        final planes = args['planes'] as List<Object?>;
        expect((planes.last as Map<Object?, Object?>)['pixelStride'], 2);
        return [note(500000), note(1000), note(2000, 0.3)];
      });
      final recognizer = OnnxBanknoteRecognizer(channel: channel);
      addTearDown(recognizer.dispose);
      final frame = createFakeCameraFrame(
        rotationDegrees: 90,
        planes: [
          FramePlane(bytes: Uint8List(12), bytesPerRow: 6, bytesPerPixel: 1),
          FramePlane(bytes: Uint8List(4), bytesPerRow: 4, bytesPerPixel: 2),
          FramePlane(bytes: Uint8List(4), bytesPerRow: 4, bytesPerPixel: 2),
        ],
      );
      final result = await recognizer.recognize(frame);
      final detections = result.getRight().toNullable()!;
      expect(detections.map((d) => d.denomination), [
        BanknoteDenomination.vnd500000,
        BanknoteDenomination.vnd1000,
      ]);
      expect(detections.first.boundingBox.width, closeTo(0.7, 1e-9));
      expect(frame.isReleased, false);
      frame.release();
    },
  );

  test(
    'invalid candidate fails whole response, not false single-note success',
    () async {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'dispose' ? null : [note(1000), note(9)],
      );
      final recognizer = OnnxBanknoteRecognizer(channel: channel);
      addTearDown(recognizer.dispose);
      expect(
        (await recognizer.recognize(validFrame())).getLeft().toNullable(),
        BanknoteFailure.inference,
      );
    },
  );

  test('malformed top-level response returns typed failure', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'dispose'
          ? null
          : <String, Object>{'unexpected': true},
    );
    final recognizer = OnnxBanknoteRecognizer(channel: channel);
    addTearDown(recognizer.dispose);
    expect(
      (await recognizer.recognize(validFrame())).getLeft().toNullable(),
      BanknoteFailure.inference,
    );
  });

  for (final (code, expected) in [
    ('model_unavailable', BanknoteFailure.missingModel),
    ('model_init_failed', BanknoteFailure.initialization),
    ('unsupported_input', BanknoteFailure.unsupportedInput),
    ('inference_failed', BanknoteFailure.inference),
  ]) {
    test('maps native $code failure', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method != 'dispose') throw PlatformException(code: code);
        return null;
      });
      final recognizer = OnnxBanknoteRecognizer(channel: channel);
      addTearDown(recognizer.dispose);
      expect(
        (await recognizer.recognize(validFrame())).getLeft().toNullable(),
        expected,
      );
    });
  }

  test(
    'bounds concurrent inference and rejects result after dispose',
    () async {
      final delayed = Completer<List<Object?>>();
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'dispose' ? null : delayed.future,
      );
      final recognizer = OnnxBanknoteRecognizer(channel: channel);
      final pending = recognizer.recognize(validFrame());
      expect(
        (await recognizer.recognize(validFrame())).getLeft().toNullable(),
        BanknoteFailure.busy,
      );
      recognizer.dispose();
      delayed.complete([note(1000)]);
      expect((await pending).getLeft().toNullable(), BanknoteFailure.disposed);
    },
  );

  test(
    'released or wrong rotation frame never crosses platform boundary',
    () async {
      final recognizer = OnnxBanknoteRecognizer(channel: channel);
      addTearDown(recognizer.dispose);
      final frame = validFrame()..release();
      expect(
        (await recognizer.recognize(frame)).getLeft().toNullable(),
        BanknoteFailure.unsupportedInput,
      );
      expect(
        (await recognizer.recognize(
          createFakeCameraFrame(rotationDegrees: 45),
        )).getLeft().toNullable(),
        BanknoteFailure.unsupportedInput,
      );
    },
  );
}
