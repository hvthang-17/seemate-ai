import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_agentic_starter/features/online_detection/data/dio_online_detection_repository.dart';
import 'package:flutter_agentic_starter/features/online_detection/domain/online_detection.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  late RequestOptions request;
  Future<ResponseBody> Function(Future<void>?)? respond;
  int status = 200;
  Object? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    await requestStream?.drain<void>();
    if (respond case final callback?) return callback(cancelFuture);
    return ResponseBody.fromString(jsonEncode(body), status);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter adapter;
  late DioOnlineDetectionRepository repository;
  final request = OnlineRequest.find('probe-1', 'chìa khóa');
  final image = (
    bytes: Uint8List.fromList([255, 216]),
    timestamp: DateTime.utc(2026),
  );

  setUp(() {
    adapter = _Adapter();
    repository = DioOnlineDetectionRepository(
      Uri.parse('https://example.test/v1/detect'),
      adapter: adapter,
    );
    addTearDown(repository.close);
  });

  Future<OnlineResult> detect([Future<void>? cancelled]) => repository.detect(
    request,
    image,
    cancelled: cancelled ?? Completer<void>().future,
    onSent: () {},
  );

  Matcher fails(OnlineFailure failure) => throwsA(
    isA<OnlineDetectionException>().having(
      (e) => e.failure,
      'failure',
      failure,
    ),
  );

  test('sends one multipart image and reads the validated result', () async {
    adapter.body = {
      'requestId': request.id,
      'status': 'recognized',
      'objects': [
        {'name': request.target, 'position': 'left'},
      ],
    };
    final result = await detect();
    expect(result.objects.single, (
      name: 'chìa khóa',
      position: OnlinePosition.left,
    ));
    expect(adapter.request.followRedirects, isFalse);
    expect(adapter.request.method, 'POST');
    final form = adapter.request.data as FormData;
    expect(Map.fromEntries(form.fields), {
      'requestId': request.id,
      'task': 'find',
      'language': 'vi',
      'target': request.target,
    });
    expect(form.files.single.key, 'image');
    expect(form.files.single.value.contentType.toString(), 'image/jpeg');
  });

  test('rejects unknown enum, wrong ID, and wrong target', () async {
    for (final body in [
      {'requestId': request.id, 'status': 'novel', 'objects': <Object>[]},
      {'requestId': 'other', 'status': 'uncertain', 'objects': <Object>[]},
      {
        'requestId': request.id,
        'status': 'recognized',
        'objects': [
          {'name': request.target, 'position': 'north'},
        ],
      },
      {
        'requestId': request.id,
        'status': 'recognized',
        'objects': [
          {'name': 'cốc', 'position': 'center'},
        ],
      },
    ]) {
      adapter.body = body;
      await expectLater(detect(), fails(OnlineFailure.invalidResponse));
    }
  });

  test('maps quota, upstream timeout and transport timeout', () async {
    adapter.status = 429;
    adapter.body = {
      'requestId': request.id,
      'error': {'code': 'quota_exceeded'},
    };
    await expectLater(detect(), fails(OnlineFailure.quota));
    adapter.status = 504;
    adapter.body = {
      'requestId': request.id,
      'error': {'code': 'upstream_timeout'},
    };
    await expectLater(detect(), fails(OnlineFailure.timeout));
    adapter.respond = (_) async => throw DioException(
      requestOptions: adapter.request,
      type: DioExceptionType.receiveTimeout,
    );
    await expectLater(detect(), fails(OnlineFailure.timeout));
  });

  test(
    'distinguishes backend unreachable from backend upstream failure',
    () async {
      adapter.status = 502;
      adapter.body = {
        'requestId': request.id,
        'error': {'code': 'upstream_error'},
      };
      await expectLater(detect(), fails(OnlineFailure.upstream));
      adapter.respond = (_) async => throw DioException(
        requestOptions: adapter.request,
        type: DioExceptionType.connectionError,
      );
      await expectLater(detect(), fails(OnlineFailure.serverUnreachable));
    },
  );

  test('cancellation reaches the HTTP adapter', () async {
    final cancelled = Completer<void>();
    final reachesAdapter = Completer<void>();
    final transportStopped = Completer<void>();
    adapter.respond = (signal) async {
      reachesAdapter.complete();
      await signal!;
      transportStopped.complete();
      throw DioException.requestCancelled(
        requestOptions: adapter.request,
        reason: null,
      );
    };
    final assertion = expectLater(
      detect(cancelled.future),
      fails(OnlineFailure.cancelled),
    );
    await reachesAdapter.future;
    cancelled.complete();
    await transportStopped.future;
    await assertion;
  });
}
