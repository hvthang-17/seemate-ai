import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agentic_starter/shared/assistance_contracts/assistance_contracts.dart';

void main() {
  group('CommandResult parser', () {
    test(
      'parses planned aliases and settings without broad phrase matches',
      () {
        final phrases = <String, AssistanceAction>{
          'đồ vật': AssistanceAction.recognizeObjects,
          'xem phía trước': AssistanceAction.recognizeObjects,
          'đọc tiền': AssistanceAction.recognizeBanknotes,
          'đọc tiếp': AssistanceAction.continueReading,
          'nhắc lại': AssistanceAction.repeatReading,
          'im lặng': AssistanceAction.stopReading,
          'chụp văn bản': AssistanceAction.captureText,
          'cài đặt': AssistanceAction.openSettings,
          'cài đặt tốc độ đọc': AssistanceAction.openSettings,
          'đọc nhanh hơn': AssistanceAction.increaseSpeechRate,
          'đọc chậm hơn': AssistanceAction.decreaseSpeechRate,
          'tốc độ mặc định': AssistanceAction.resetSpeechRate,
          'tốc độ hiện tại': AssistanceAction.querySpeechRate,
          'hướng dẫn': AssistanceAction.help,
          'tôi có thể nói gì': AssistanceAction.help,
        };
        for (final entry in phrases.entries) {
          expect(CommandResult.parse(entry.key).action, entry.value);
          expect(CommandResult.parse('xin ${entry.key}').action, isNull);
        }
      },
    );

    test('supports prompted search and exact target with classifier', () {
      for (final phrase in ['tìm đồ vật', 'tìm vật']) {
        final result = CommandResult.parse(phrase);
        expect(result.action, AssistanceAction.findObject);
        expect(result.targetKey, isNull);
        expect(result.isSupported, isTrue);
      }
      expect(CommandResult.parse('tìm cái ghế').targetKey, ObjectKey.chair);
      expect(CommandResult.parse('tìm cái vật không tồn tại').isSupported, isFalse);
    });
    test(
      'parses exact banknote controls without accepting surrounding speech',
      () {
        expect(
          CommandResult.parse('nhận diện tiền').action,
          AssistanceAction.recognizeBanknotes,
        );
        expect(
          CommandResult.parse('ĐỌC MỆNH GIÁ!').action,
          AssistanceAction.recognizeBanknotes,
        );
        expect(
          CommandResult.parse('tiếp tục đọc').action,
          AssistanceAction.continueReading,
        );
        expect(
          CommandResult.parse('nghe lại').action,
          AssistanceAction.repeatReading,
        );
        expect(
          CommandResult.parse('tôi muốn nhận diện tiền').isUnderstood,
          isFalse,
        );
        expect(CommandResult.parse('nghe lại câu nói').isUnderstood, isFalse);
        expect(CommandResult.parse('').isUnderstood, isFalse);
        expect(
          CommandResult.parse('nhận diện').action,
          AssistanceAction.recognizeObjects,
        );
        expect(
          CommandResult.parse('chụp').action,
          AssistanceAction.captureText,
        );
      },
    );

    test('parses return home and rejects incomplete command matches', () {
      expect(
        CommandResult.parse('QUAY LẠI!').action,
        AssistanceAction.returnHome,
      );
      expect(CommandResult.parse('tôi nói quay lại').isUnderstood, isFalse);
      expect(CommandResult.parse('quay lại đi đâu').isUnderstood, isFalse);
    });
    test('parses stopReading commands', () {
      final res1 = CommandResult.parse('dừng đọc');
      expect(res1.action, AssistanceAction.stopReading);
      expect(res1.isUnderstood, isTrue);

      final res2 = CommandResult.parse('ngừng phát âm');
      expect(res2.action, AssistanceAction.stopReading);
    });

    test('parses readText commands', () {
      final res = CommandResult.parse('đọc văn bản');
      expect(res.action, AssistanceAction.readText);
      expect(res.isUnderstood, isTrue);
    });

    test(
      'normalizes short capture commands without mistaking them for read',
      () {
        expect(
          CommandResult.parse('  CHỤP   VÀ ĐỌC VĂN BẢN! ').action,
          AssistanceAction.captureText,
        );
        expect(
          CommandResult.parse('chụp').action,
          AssistanceAction.captureText,
        );
        expect(CommandResult.parse('tôi đang đọc sách').isUnderstood, isFalse);
        expect(CommandResult.parse('tìm nước ngọt').isSupported, isFalse);
      },
    );

    test('parses recognizeObjects commands', () {
      final res = CommandResult.parse('nhận diện đồ vật');
      expect(res.action, AssistanceAction.recognizeObjects);
      expect(res.isUnderstood, isTrue);
    });

    test('parses findObject command with supported target', () {
      final res = CommandResult.parse('tìm chai nước');
      expect(res.action, AssistanceAction.findObject);
      expect(res.targetKey, ObjectKey.bottle);
      expect(res.isSupported, isTrue);
    });

    test('handles findObject command with unsupported target gracefully', () {
      final res = CommandResult.parse('tìm con mèo');
      expect(res.action, AssistanceAction.findObject);
      expect(res.targetKey, isNull);
      expect(res.isSupported, isFalse);
      expect(res.failureReason, isNotNull);
    });

    test('handles empty or unrecognized transcript', () {
      final resEmpty = CommandResult.parse('');
      expect(resEmpty.isUnderstood, isFalse);

      final resUnknown = CommandResult.parse('hôm nay thời tiết thế nào');
      expect(resUnknown.isUnderstood, isFalse);
    });
  });

  group('FakeVoiceCommandService', () {
    test('returns queued command result', () async {
      final service = FakeVoiceCommandService();
      service.enqueueResult(
        const CommandResult(
          isUnderstood: true,
          isSupported: true,
          action: AssistanceAction.readText,
        ),
      );

      final result = await service.listenForCommand();
      expect(result.action, AssistanceAction.readText);
    });
  });
}
