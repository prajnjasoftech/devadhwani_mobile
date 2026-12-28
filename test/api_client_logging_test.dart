import 'dart:async';
import 'dart:typed_data';

import 'package:devadhwani/core/api/api_client.dart';
import 'package:devadhwani/core/api/api_interceptors.dart';
import 'package:devadhwani/core/network/network_info.dart';
import 'package:devadhwani/core/storage/secure_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Network extends Mock implements NetworkInfo {}

class _Storage extends Mock implements SecureStorageService {}

class _Adapter implements HttpClientAdapter {
  final int status;

  _Adapter(this.status);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromString(
        '{"message": "secret-reply"}',
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
}

void main() {
  for (final status in [200, 422, 500]) {
    test('prints nothing for a $status response', () async {
      final network = _Network();
      final storage = _Storage();
      when(() => network.isConnected).thenAnswer((_) async => true);
      when(storage.getToken).thenAnswer((_) async => 'secret-token');
      final client = ApiClient(
        networkInfo: network,
        authInterceptor: AuthInterceptor(storage: storage),
        dio: Dio()..httpClientAdapter = _Adapter(status),
      );
      final printed = <String>[];
      final result = await runZoned(
        () => client.post(
          path: '/login',
          data: {'password': 'secret-password'},
          fromJson: (json) => (json as Map<String, dynamic>)['message'],
        ),
        zoneSpecification: ZoneSpecification(
          print: (_, __, ___, line) => printed.add(line),
        ),
      );
      expect(result.isRight(), status == 200);
      expect(printed, isEmpty);
    });
  }
}
