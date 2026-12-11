import 'dart:convert';

import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiClient _client(MockClientHandler handler) =>
    ApiClient(baseUrl: 'http://api.test/api', httpClient: MockClient(handler));

void main() {
  test('sends JSON headers, query and body; decodes JSON', () async {
    late http.Request captured;
    final client = _client((request) async {
      captured = request;
      return http.Response('{"ok":true}', 201);
    });

    final json = await client.post('/things', {'a': 1});

    expect(json, {'ok': true});
    expect(captured.method, 'POST');
    expect(captured.url.toString(), 'http://api.test/api/things');
    expect(captured.headers['Accept'], 'application/json');
    expect(captured.headers['Content-Type'], startsWith('application/json'));
    expect(jsonDecode(captured.body), {'a': 1});

    await client.get('/things', query: {'search': 'a b'});
    expect(captured.url.toString(), 'http://api.test/api/things?search=a+b');
  });

  test('204 returns an empty map', () async {
    final client = _client((_) async => http.Response('', 204));
    await expectLater(client.delete('/things/1'), completes);
  });

  test(
    '422 -> ValidationException with the first message per field (R-21)',
    () {
      final client = _client(
        (_) async => http.Response(
          jsonEncode({
            'message': 'The email has already been taken.',
            'errors': {
              'email': ['The email has already been taken.', 'second'],
              'name': ['The name field is required.'],
            },
          }),
          422,
        ),
      );

      expect(
        client.post('/things', {}),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.fieldErrors,
            'fieldErrors',
            {
              'email': 'The email has already been taken.',
              'name': 'The name field is required.',
            },
          ),
        ),
      );
    },
  );

  test('404 -> NotFoundException', () {
    final client = _client((_) async => http.Response('{"message":"x"}', 404));
    expect(client.delete('/things/9'), throwsA(isA<NotFoundException>()));
  });

  test('500 -> ApiException naming the status', () {
    final client = _client((_) async => http.Response('boom', 500));
    expect(
      client.get('/things'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('HTTP 500'),
        ),
      ),
    );
  });

  test('network failure -> readable ApiException', () {
    final client = _client((_) async => throw http.ClientException('refused'));
    expect(
      client.get('/things'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('Is the backend running?'),
        ),
      ),
    );
  });

  test('non-JSON body -> MalformedResponseException', () {
    final client = _client((_) async => http.Response('<html>', 200));
    expect(client.get('/things'), throwsA(isA<MalformedResponseException>()));
  });
}
