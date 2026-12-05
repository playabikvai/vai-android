import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

Json object(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
List<Json> rows(Object? value) =>
    value is List ? value.whereType<Map>().map(object).toList() : [];
String label(Object? value, [String fallback = '']) =>
    value is String && value.trim().isNotEmpty ? value : fallback;

class VaiFailure implements Exception {
  VaiFailure(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

class VaiApi {
  static const origin = 'https://vai.playabik.co';
  static const auth = '/api/vai/auth';
  static const music = '/api/music';
  static const social = '/api/vai/social';
  static const likedKey = 'vai:liked-tracks:v1';
  static const playlistKey = 'vai:playlists:v1';
  static const recordingKey = 'vai:playlist:recordings:v1';
  static const savedKey = 'vai:saved-releases:v1';

  VaiApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final _storage = const FlutterSecureStorage();
  String? _session;
  String? _signup;

  Future<void> restore() async {
    _session = await _storage.read(key: 'vai_session');
  }

  Map<String, String> get mediaHeaders => {
    if (_session != null) 'Cookie': 'vai_session=$_session',
  };

  Uri uri(String path, [Map<String, String>? query]) {
    final parsed = Uri.parse(origin).resolve(path);
    if (parsed.origin != origin) {
      throw ArgumentError('Expected a VAI API URL');
    }
    return query == null ? parsed : parsed.replace(queryParameters: query);
  }

  Future<Json> get(String path, [Map<String, String>? query]) =>
      request('GET', path, query: query);

  Future<Json> request(
    String method,
    String path, {
    Json data = const {},
    Map<String, String>? query,
  }) async {
    const diagnostics = bool.fromEnvironment('VAI_AUTH_DIAGNOSTICS');
    final traceLogin = diagnostics && method == 'POST' && path == '$auth/login';
    if (traceLogin) {
      developer.log(
        jsonEncode({
          'method': method,
          'path': path,
          'body': {'identifier': data['identifier'], 'password': '[REDACTED]'},
        }),
        name: 'VAI auth',
      );
    }
    final request = http.Request(method, uri(path, query))
      ..followRedirects = false
      ..headers.addAll({
        if (_session != null || (path.startsWith('$auth/') && _signup != null))
          'Cookie': [
            if (_session != null) 'vai_session=$_session',
            if (path.startsWith('$auth/') && _signup != null)
              'vai_signup=$_signup',
          ].join('; '),
        'Accept': 'application/json',
        if (method != 'GET') ...{
          'Content-Type': 'application/json',
          'Origin': origin,
          'X-Vai-Auth': '1',
          'X-Vai-Social': '1',
        },
      });
    if (method != 'GET') request.body = jsonEncode(data);
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 35));
    final setCookie = response.headers['set-cookie'];
    if (path.startsWith('$auth/') && setCookie != null) {
      final draft = RegExp(r'(?:^|,\s*)vai_signup=([^;,]*)')
          .firstMatch(setCookie);
      if (draft != null) {
        _signup = draft.group(1)!.isEmpty ? null : draft.group(1);
      }
    }
    final session = setCookie == null
        ? null
        : RegExp(r'(?:^|,\s*)vai_session=([^;,]*)').firstMatch(setCookie);
    if (session != null) {
      final token = session.group(1)!;
      if (token.isEmpty) {
        await clear();
      } else {
        _session = token;
        await _storage.write(key: 'vai_session', value: token);
      }
    }
    Json payload;
    try {
      payload = object(jsonDecode(utf8.decode(response.bodyBytes)));
    } on FormatException {
      throw VaiFailure(
        response.statusCode,
        'VAI returned an unexpected response.',
      );
    }
    if (traceLogin) {
      developer.log(
        jsonEncode({
          'status': response.statusCode,
          'error': payload['error'],
          'message': payload['message'],
        }),
        name: 'VAI auth',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw VaiFailure(
        response.statusCode,
        label(payload['message'], label(payload['error'], 'Request failed.')),
      );
    }
    return payload;
  }

  Future<void> clear() async {
    _session = null;
    _signup = null;
    await _storage.delete(key: 'vai_session');
  }

  Future<Json> session() async => object((await get('$auth/me'))['user']);
  Future<Json> login(String identifier, String password) async {
    final result = await request(
      'POST',
      '$auth/login',
      data: {'identifier': identifier, 'password': password},
    );
    if (result['authenticated'] != true || _session == null) {
      throw VaiFailure(502, 'VAI did not open an account session.');
    }
    final user = await session();
    if (user.isEmpty) throw VaiFailure(502, 'VAI did not return your account.');
    return user;
  }

  Future<void> startSignup(String email) async {
    _signup = null;
    await request('POST', '$auth/signup/start', data: {'email': email});
  }

  Future<void> verifySignup(String code) async {
    await request('POST', '$auth/email/verify', data: {'code': code});
  }

  Future<void> resendSignup() async {
    await request('POST', '$auth/signup/resend');
  }

  Future<Json> finishSignup(Json profile) async {
    final result = await request('POST', '$auth/signup/finish', data: profile);
    final user = object(result['user']);
    if (result['authenticated'] != true || user.isEmpty || _session == null) {
      throw VaiFailure(502, 'VAI did not open an account session.');
    }
    return user;
  }

  Future<List<Track>> home() async =>
      rows((await get('$music/home'))['results']).map(Track.new).toList();

  Future<List<Json>> search(String query, String type) async => rows(
    (await get('$music/search', {'query': query, 'type': type}))['results'],
  );

  Future<void> updateCollection(void Function(Json values) update) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final current = await get('$auth/account-state');
      final values = object(current['values']);
      update(values);
      try {
        await request(
          'PUT',
          '$auth/account-state',
          data: {'revision': current['revision'], 'values': values},
        );
        return;
      } on VaiFailure catch (error) {
        if (error.status != 409 || attempt == 2) rethrow;
      }
    }
  }

  void close() => _client.close();
}

Object? collectionValue(Json values, String key) {
  final raw = values[key];
  if (raw is! String) return null;
  try {
    return jsonDecode(raw);
  } on FormatException {
    return null;
  }
}

class Track {
  Track(this.json);
  final Json json;
  String get id =>
      label(json['id'], label(json['track_id'])).replaceFirst('music:', '');
  String get title => label(json['title'], 'Untitled');
  String get artist => label(json['artist'], 'VAI Music');
  String get album => label(json['album']);
  String get art => label(json['coverHQ'], label(json['cover']));
  bool get sample => id.startsWith('sample-');
  int get duration => (json['duration'] as num?)?.round() ?? 0;
  Json get saved => {
    'id': id,
    'title': title,
    'artist': artist,
    'cover': label(json['cover']),
    'album': album,
    'duration': duration,
  };
}
