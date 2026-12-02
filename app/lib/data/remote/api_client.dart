import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class NetworkException extends ApiException {
  NetworkException([String message = '网络开小差了，请重试']) : super(message);
}

/// 极薄的一层 HTTP 封装：统一 JSON、超时、错误文案。
class ApiClient {
  ApiClient({required this.baseUrl, http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  String? token;

  static const Duration timeout = Duration(seconds: 15);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{'Content-Type': 'application/json; charset=utf-8'};
    if (auth && token != null) headers['Authorization'] = 'Bearer $token';
    final req = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) req.body = jsonEncode(body);

    http.StreamedResponse res;
    try {
      res = await _client.send(req).timeout(timeout);
    } on TimeoutException {
      throw NetworkException('请求超时了，检查一下网络');
    } on SocketException {
      throw NetworkException();
    } on HttpException {
      throw NetworkException();
    }

    final text = await res.stream.bytesToString();
    final decoded = text.isEmpty ? null : _tryDecode(text);

    if (res.statusCode >= 200 && res.statusCode < 300) return decoded;

    var message = '请求失败（${res.statusCode}）';
    if (decoded is Map && decoded['detail'] is String) {
      message = decoded['detail'] as String;
    } else if (decoded is Map && decoded['detail'] is List && (decoded['detail'] as List).isNotEmpty) {
      final first = (decoded['detail'] as List).first;
      if (first is Map && first['msg'] != null) message = first['msg'].toString();
    }
    throw ApiException(message, statusCode: res.statusCode);
  }

  dynamic _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  Future<Map<String, dynamic>> _map(String method, String path, {Map<String, dynamic>? body, bool auth = true}) async {
    final data = await _send(method, path, body: body, auth: auth);
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>?> register(String email, String password, String nickname) async {
    final data = await _send('POST', '/api/auth/register',
        body: {'email': email, 'password': password, 'nickname': nickname}, auth: false);
    return (data as Map?)?.cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _send('POST', '/api/auth/login', body: {'email': email, 'password': password}, auth: false);
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> refresh() => _map('POST', '/api/auth/refresh');

  Future<Map<String, dynamic>> me() => _map('GET', '/api/auth/me');

  Future<void> logout() async {
    await _send('POST', '/api/auth/logout');
  }

  Future<Map<String, dynamic>> today() => _map('GET', '/api/plan/today');

  Future<Map<String, dynamic>> overview() => _map('GET', '/api/plan/overview');

  Future<Map<String, dynamic>> setStartDate(String isoDate) =>
      _map('PUT', '/api/plan/start-date', body: {'start_date': isoDate});

  Future<Map<String, dynamic>> checkin(int taskId, int minutes) =>
      _map('POST', '/api/checkin', body: {'task_id': taskId, 'minutes_spent': minutes});

  Future<void> undoCheckin(int taskId) => _send('DELETE', '/api/checkin/$taskId');

  Future<Map<String, dynamic>> stats() => _map('GET', '/api/stats');

  Future<List<dynamic>> notes({int? dayIndex, String? keyword}) async {
    final q = <String, String>{};
    if (dayIndex != null) q['day_index'] = '$dayIndex';
    if (keyword != null && keyword.trim().isNotEmpty) q['keyword'] = keyword.trim();
    final path = '/api/notes${q.isEmpty ? '' : '?${Uri(queryParameters: q).query}'}';
    final data = await _send('GET', path);
    return (data as List?) ?? const [];
  }

  Future<Map<String, dynamic>> createNote(int dayIndex, String content) =>
      _map('POST', '/api/notes', body: {'day_index': dayIndex, 'content': content});

  Future<Map<String, dynamic>> updateNote(int id, String content, {int? dayIndex}) => _map(
        'PUT',
        '/api/notes/$id',
        body: {
          'content': content,
          if (dayIndex != null) 'day_index': dayIndex,
        },
      );

  Future<void> deleteNote(int id) => _send('DELETE', '/api/notes/$id');

  Future<List<dynamic>> mistakes({int? dayIndex, String? keyword, bool unmasteredOnly = false}) async {
    final q = <String, String>{};
    if (dayIndex != null) q['day_index'] = '$dayIndex';
    if (keyword != null && keyword.trim().isNotEmpty) q['keyword'] = keyword.trim();
    if (unmasteredOnly) q['unmastered'] = 'true';
    final path = '/api/mistakes${q.isEmpty ? '' : '?${Uri(queryParameters: q).query}'}';
    final data = await _send('GET', path);
    return (data as List?) ?? const [];
  }

  Future<Map<String, dynamic>> createMistake(int dayIndex, String question, String reason) => _map(
        'POST',
        '/api/mistakes',
        body: {'day_index': dayIndex, 'question': question, 'reason': reason},
      );

  Future<Map<String, dynamic>> updateMistake(
    int id, {
    String? question,
    String? reason,
    bool? mastered,
    int? dayIndex,
  }) =>
      _map('PUT', '/api/mistakes/$id', body: {
        if (question != null) 'question': question,
        if (reason != null) 'reason': reason,
        if (mastered != null) 'mastered': mastered,
        if (dayIndex != null) 'day_index': dayIndex,
      });

  Future<void> deleteMistake(int id) => _send('DELETE', '/api/mistakes/$id');
}
