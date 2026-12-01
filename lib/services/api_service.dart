import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/strings.dart';
import '../models/api_models.dart';

/// What went wrong, so every screen can show the same plain-language message (in the user's language) with a next step.
enum ApiErrorKind { unreachable, timeout, address, tooBig, unsupported, server, unexpected, detail }

class ApiException implements Exception {
  /// English text. For [ApiErrorKind.detail] this is the server's own user-facing sentence.
  final String message;
  final ApiErrorKind kind;
  ApiException(this.message, {this.kind = ApiErrorKind.detail});

  /// Friendly message in [lang] ('en' or 'ms').
  String text(String lang) => kind == ApiErrorKind.detail ? message : S.t('err_${kind.name}', lang);

  @override
  String toString() => message;
}

const _unreachable = 'Cannot reach the server. Check that the backend is running, that your phone/emulator can see it, '
    'and that the address in Settings is correct.';

class ApiService {
  final String baseUrl;
  ApiService(this.baseUrl);

  Uri _u(String path) => Uri.parse('${baseUrl.trim().replaceAll(RegExp(r'/+$'), '')}$path');

  /// IMPORTANT: always decode the bytes as UTF-8. The server sends 'application/json' without a charset,
  /// and package:http would then guess Latin-1 and garble Bahasa Malaysia text and symbols.
  dynamic _decodeAny(http.Response r) {
    final body = utf8.decode(r.bodyBytes);
    dynamic data;
    try {
      data = jsonDecode(body);
    } catch (_) {
      throw ApiException('The server sent an unexpected reply.', kind: r.statusCode >= 500 ? ApiErrorKind.server : ApiErrorKind.unexpected);
    }
    if (r.statusCode >= 400) {
      if (r.statusCode == 413) throw ApiException('The file is too large.', kind: ApiErrorKind.tooBig);
      if (r.statusCode == 415) throw ApiException('That file type is not supported.', kind: ApiErrorKind.unsupported);
      if (r.statusCode >= 500) throw ApiException('The server had a problem.', kind: ApiErrorKind.server);
      if (data is Map && data['detail'] is String) throw ApiException(data['detail'] as String); // written for the user by the server
      throw ApiException('The request was not accepted.', kind: ApiErrorKind.unexpected);
    }
    return data;
  }

  Map<String, dynamic> _decode(http.Response r) {
    final d = _decodeAny(r);
    if (d is Map) return Map<String, dynamic>.from(d);
    throw ApiException('The server sent an unexpected reply.', kind: ApiErrorKind.unexpected);
  }

  Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException(_unreachable, kind: ApiErrorKind.unreachable);
    } on http.ClientException {
      throw ApiException(_unreachable, kind: ApiErrorKind.unreachable);
    } on TimeoutException {
      throw ApiException('The server took too long to answer. Please try again.', kind: ApiErrorKind.timeout);
    } on FormatException {
      throw ApiException('The server address looks wrong. Please check it in Settings.', kind: ApiErrorKind.address);
    }
  }

  Future<Map<String, dynamic>> health() => _guard(() async {
        final r = await http.get(_u('/health')).timeout(const Duration(seconds: 8));
        return _decode(r);
      });

  Future<JobStatus> upload(Uint8List bytes, String filename, String lang) => _guard(() async {
        final req = http.MultipartRequest('POST', _u('/api/v1/reports'));
        req.fields['lang'] = lang;
        req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
        final streamed = await req.send().timeout(const Duration(seconds: 180));
        final res = await http.Response.fromStream(streamed);
        return JobStatus.fromJson(_decode(res));
      });

  Future<JobStatus> getJob(String id) => _guard(() async {
        final r = await http.get(_u('/api/v1/jobs/$id')).timeout(const Duration(seconds: 20));
        return JobStatus.fromJson(_decode(r));
      });

  Map<String, String> get _json => const {'Content-Type': 'application/json; charset=utf-8'};

  /// Starts the (possibly slow) interpretation of an uploaded job. Poll [getJob] until status == 'done'.
  Future<JobStatus> interpret(String id, List<Map<String, dynamic>> rows, Map<String, dynamic> patient, String lang) =>
      _guard(() async {
        final r = await http
            .post(_u('/api/v1/jobs/$id/interpret'),
                headers: _json, body: utf8.encode(jsonEncode({'results': rows, 'patient': patient, 'lang': lang})))
            .timeout(const Duration(seconds: 30));
        return JobStatus.fromJson(_decode(r));
      });

  /// Stateless interpretation (used to translate a saved report or to answer "were you fasting?").
  Future<Map<String, dynamic>> interpretNow(
          List<Map<String, dynamic>> rows, Map<String, dynamic> patient, String lang, List<String> unmatched) =>
      _guard(() async {
        final r = await http
            .post(_u('/api/v1/interpret'),
                headers: _json,
                body: utf8.encode(jsonEncode({'results': rows, 'patient': patient, 'lang': lang, 'unmatched_lines': unmatched})))
            .timeout(const Duration(minutes: 5));
        return _decode(r);
      });

  Future<List<MarkerInfo>> markers(String lang) => _guard(() async {
        final r = await http.get(_u('/api/v1/markers?lang=$lang')).timeout(const Duration(seconds: 15));
        final d = _decodeAny(r);
        if (d is! List) throw ApiException('The server sent an unexpected reply.', kind: ApiErrorKind.unexpected);
        return d.whereType<Map>().map((e) => MarkerInfo.fromJson(Map<String, dynamic>.from(e))).toList();
      });

  /// 'Foods that may help'. Only marker ids + direction of the NOT-normal results are sent (no values, no report).
  Future<Map<String, dynamic>> diet(List<Map<String, String>> flagged, String lang) => _guard(() async {
        final r = await http
            .post(_u('/api/v1/diet'), headers: _json, body: utf8.encode(jsonEncode({'flagged': flagged, 'lang': lang})))
            .timeout(const Duration(seconds: 20));
        return _decode(r);
      });

  Future<void> deleteJob(String id) => _guard(() async {
        await http.delete(_u('/api/v1/jobs/$id')).timeout(const Duration(seconds: 10));
      });
}
