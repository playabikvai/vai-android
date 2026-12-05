import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vai_music/api.dart';

http.Response jsonResponse(Json body, {int status = 200, String? cookies}) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json', 'set-cookie': ?cookies},
    );

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test(
    'password sign-in verifies the session before loading the catalog',
    () async {
      final calls = <String>[];
      final api = VaiApi(
        client: MockClient((req) async {
          calls.add(req.url.path);
          switch (req.url.path) {
            case '/api/vai/auth/login':
              expect(req.method, 'POST');
              expect(req.headers['Origin'], VaiApi.origin);
              expect(req.headers['X-Vai-Auth'], '1');
              expect(jsonDecode(req.body), {
                'identifier': 'listener',
                'password': 'test-only-password',
              });
              return jsonResponse({
                'authenticated': true,
              }, cookies: 'vai_session=signed-token; Path=/; HttpOnly');
            case '/api/vai/auth/me':
              expect(req.headers['Cookie'], 'vai_session=signed-token');
              return jsonResponse({
                'authenticated': true,
                'user': {'id': 'listener'},
              });
            case '/api/music/home':
              expect(req.headers['Cookie'], 'vai_session=signed-token');
              return jsonResponse({
                'results': [
                  {'id': 'track-one', 'title': 'First song'},
                ],
              });
            default:
              fail('Unexpected path ${req.url.path}');
          }
        }),
      );
      addTearDown(api.close);

      expect(
        (await api.login('listener', 'test-only-password'))['id'],
        'listener',
      );
      expect((await api.home()).single.title, 'First song');
      expect(calls, [
        '/api/vai/auth/login',
        '/api/vai/auth/me',
        '/api/music/home',
      ]);
      expect(
        await const FlutterSecureStorage().read(key: 'vai_session'),
        'signed-token',
      );
    },
  );

  test(
    'email verification maintains its draft until account completion',
    () async {
      final api = VaiApi(
        client: MockClient((req) async {
          switch (req.url.path) {
            case '/api/vai/auth/signup/start':
              expect(jsonDecode(req.body), {'email': 'new@example.invalid'});
              return jsonResponse(
                {'sent': true},
                cookies: 'vai_signup=draft-token; Path=/api/vai/auth; HttpOnly',
              );
            case '/api/vai/auth/email/verify':
              expect(req.headers['Cookie'], 'vai_signup=draft-token');
              expect(jsonDecode(req.body), {'code': '01234'});
              return jsonResponse({'verified': true});
            case '/api/vai/auth/signup/finish':
              expect(req.headers['Cookie'], 'vai_signup=draft-token');
              return jsonResponse(
                {
                  'authenticated': true,
                  'user': {'id': 'new'},
                },
                status: 201,
                cookies: 'vai_session=account-token; Path=/; HttpOnly, vai_signup=; Max-Age=0; Path=/api/vai/auth',
              );
            case '/api/music/home':
              expect(req.headers['Cookie'], 'vai_session=account-token');
              return jsonResponse({'results': []});
            default:
              fail('Unexpected path ${req.url.path}');
          }
        }),
      );
      addTearDown(api.close);

      await api.startSignup('new@example.invalid');
      await api.verifySignup('01234');
      expect(api.mediaHeaders, isEmpty);
      expect((await api.finishSignup({'username': 'new'}))['id'], 'new');
      await api.home();
    },
  );
}
