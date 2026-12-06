import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../domain/online_detection.dart';

/// Owns a dedicated transport with no logging, caching or retry interceptors.
final class DioOnlineDetectionRepository implements OnlineDetectionRepository {
  DioOnlineDetectionRepository(this.endpoint, {HttpClientAdapter? adapter})
    : _dio = Dio(
        BaseOptions(
          connectTimeout: _deadline,
          sendTimeout: _deadline,
          receiveTimeout: _deadline,
          followRedirects: false,
          responseType: ResponseType.stream,
          validateStatus: (_) => true,
        ),
      ) {
    const lanHost = String.fromEnvironment('SEEMATE_ONLINE_LAN_HOST');
    final lan =
        endpoint.scheme == 'http' &&
        lanHost.isNotEmpty &&
        endpoint.host == lanHost &&
        endpoint.port == 8787;
    if ((endpoint.scheme != 'https' && !lan) ||
        endpoint.host.isEmpty ||
        endpoint.userInfo.isNotEmpty ||
        endpoint.hasQuery ||
        endpoint.hasFragment ||
        endpoint.path != '/v1/detect') {
      _dio.close();
      throw ArgumentError(
        'Expected HTTPS or the configured LAN /v1/detect endpoint',
      );
    }
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  static const _deadline = Duration(seconds: 20);
  static const _maxResponse = 16 * 1024;
  final Uri endpoint;
  final Dio _dio;

  void close() => _dio.close(force: true);

  @override
  Future<OnlineResult> detect(
    OnlineRequest request,
    CapturedJpeg image, {
    required Future<void> cancelled,
    required void Function() onSent,
  }) async {
    if (image.bytes.isEmpty || image.bytes.length > 2 * 1024 * 1024) {
      throw const OnlineDetectionException(OnlineFailure.invalidImage);
    }
    final token = CancelToken();
    unawaited(cancelled.then((_) => token.cancel()));
    try {
      return await _exchange(request, image, token, onSent).timeout(
        _deadline,
        onTimeout: () {
          token.cancel();
          throw const OnlineDetectionException(OnlineFailure.timeout);
        },
      );
    } on DioException catch (error) {
      throw OnlineDetectionException(switch (error.type) {
        DioExceptionType.cancel => OnlineFailure.cancelled,
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => OnlineFailure.timeout,
        _ => OnlineFailure.serverUnreachable,
      });
    } on FormatException {
      throw const OnlineDetectionException(OnlineFailure.invalidResponse);
    }
  }

  Future<OnlineResult> _exchange(
    OnlineRequest request,
    CapturedJpeg image,
    CancelToken token,
    void Function() onSent,
  ) async {
    final response = await _dio.postUri<ResponseBody>(
      endpoint,
      data: FormData.fromMap({
        'requestId': request.id,
        'task': request.task.name,
        'language': 'vi',
        'target': ?request.target,
        'image': MultipartFile.fromBytes(
          image.bytes,
          filename: 'frame.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
      }),
      cancelToken: token,
      onSendProgress: (sent, total) {
        if (sent == total && total > 0) onSent();
      },
    );
    final bytes = <int>[];
    final stream = response.data?.stream;
    if (stream == null) throw const FormatException('Missing response body');
    await for (final chunk in stream) {
      if (bytes.length + chunk.length > _maxResponse) {
        token.cancel();
        throw const FormatException('Oversized response');
      }
      bytes.addAll(chunk);
    }
    final body = jsonDecode(utf8.decode(bytes));
    if (body is! Map<String, dynamic> ||
        (body['requestId'] != request.id &&
            !(response.statusCode != 200 && body['requestId'] == null))) {
      throw const FormatException('Invalid response ID');
    }
    if (response.statusCode != 200) {
      final error = body['error'];
      if (error is! Map || error['code'] is! String) {
        throw const FormatException('Invalid error response');
      }
      throw OnlineDetectionException(switch ((
        response.statusCode,
        error['code'],
      )) {
        (429, 'busy') => OnlineFailure.busy,
        (429, 'quota_exceeded') => OnlineFailure.quota,
        (408, 'request_timeout') ||
        (504, 'upstream_timeout') => OnlineFailure.timeout,
        (413, 'image_too_large') ||
        (415, 'invalid_image') => OnlineFailure.invalidImage,
        (502, 'invalid_upstream_response') => OnlineFailure.invalidResponse,
        (502, 'upstream_error') || (503, _) => OnlineFailure.upstream,
        _ => OnlineFailure.invalidResponse,
      });
    }

    return _parseResult(request, body);
  }
}

OnlineResult _parseResult(OnlineRequest request, Map<String, dynamic> body) {
  final status = switch (body['status']) {
    'recognized' => OnlineStatus.recognized,
    'uncertain' => OnlineStatus.uncertain,
    'not_found_in_frame' => OnlineStatus.notFoundInFrame,
    _ => throw const FormatException('Unknown detection status'),
  };
  final items = body['objects'];
  if (body.length != 3 ||
      items is! List ||
      items.length > (request.task == OnlineTask.find ? 1 : 5) ||
      items.isNotEmpty != (status == OnlineStatus.recognized)) {
    throw const FormatException('Invalid object list');
  }
  final objects = <OnlineObject>[];
  for (final item in items) {
    if (item is! Map || item.length != 2) {
      throw const FormatException('Invalid object');
    }
    final name = item['name'];
    if (name is! String ||
        name.trim().isEmpty ||
        name.runes.length > 80 ||
        RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(name) ||
        (request.task == OnlineTask.find && name != request.target)) {
      throw const FormatException('Invalid object name');
    }
    final position = switch (item['position']) {
      'left' => OnlinePosition.left,
      'center' => OnlinePosition.center,
      'right' => OnlinePosition.right,
      'unknown' => OnlinePosition.unknown,
      _ => throw const FormatException('Unknown position'),
    };
    objects.add((name: name, position: position));
  }
  return (status: status, objects: List.unmodifiable(objects));
}
