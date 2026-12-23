import 'dart:async';
import 'dart:convert';

import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SocialApiException implements Exception {
  final String message;
  final int statusCode;

  const SocialApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class SocialApi {
  static const requestTimeout = Duration(seconds: 15);
  static Future<String?> token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, String>> headers({bool json = true}) async {
    final authToken = await token();
    return {
      if (json) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (authToken != null) 'Authorization': 'Bearer $authToken',
    };
  }

  static Uri uri(String path, [Map<String, String?> params = const {}]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final filtered = <String, String>{};
    params.forEach((key, value) {
      if (value != null && value.isNotEmpty) filtered[key] = value;
    });
    return Uri.parse('$BASE_API$cleanPath').replace(
      queryParameters: filtered.isEmpty ? null : filtered,
    );
  }

  static Future<dynamic> get(String path, [Map<String, String?> params = const {}]) {
    return _send('GET', path, params: params);
  }

  static Future<dynamic> post(
    String path, {
    Map<String, String?> params = const {},
    Object? body,
  }) {
    return _send('POST', path, params: params, body: body);
  }

  static Future<dynamic> put(String path, {Object? body}) {
    return _send('PUT', path, body: body);
  }

  static Future<dynamic> patch(String path, {Object? body}) {
    return _send('PATCH', path, body: body);
  }

  static Future<dynamic> delete(String path, [Map<String, String?> params = const {}]) {
    return _send('DELETE', path, params: params);
  }

  static Future<dynamic> deleteWithBody(String path, Object body) =>
      _send('DELETE', path, body: body);

  static Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String?> params = const {},
    Object? body,
  }) async {
    final requestHeaders = await headers();
    final requestUri = uri(path, params);
    http.Response response;

    switch (method) {
      case 'POST':
        response = await http
            .post(requestUri, headers: requestHeaders, body: _encode(body))
            .timeout(requestTimeout);
        break;
      case 'PUT':
        response = await http
            .put(requestUri, headers: requestHeaders, body: _encode(body))
            .timeout(requestTimeout);
        break;
      case 'PATCH':
        response = await http
            .patch(requestUri, headers: requestHeaders, body: _encode(body))
            .timeout(requestTimeout);
        break;
      case 'DELETE':
        response = await http.delete(requestUri, headers: requestHeaders, body: _encode(body)).timeout(requestTimeout);
        break;
      default:
        response = await http.get(requestUri, headers: requestHeaders).timeout(requestTimeout);
    }

    final decoded = _decode(response);
    if (response.statusCode >= 400) {
      final message = decoded is Map ? decoded['message'] : response.reasonPhrase;
      throw SocialApiException(
        '${message ?? 'Request failed: ${response.statusCode}'}',
        response.statusCode,
      );
    }
    return decoded;
  }

  static String? _encode(Object? body) {
    if (body == null) return null;
    if (body is String) return body;
    return jsonEncode(body);
  }

  static dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  static dynamic payload(dynamic decoded) {
    if (decoded is Map && decoded.containsKey('data')) return decoded['data'];
    return decoded;
  }

  static List<Map<String, dynamic>> list(dynamic decoded) {
    final data = payload(decoded);
    final source = data is Map && data['content'] is List ? data['content'] : data;
    if (source is! List) return [];
    return source.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Map<String, dynamic> map(dynamic decoded) {
    final data = payload(decoded);
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }

  static Future<String?> mediaUrl(String? mediaIdOrUrl) async {
    if (mediaIdOrUrl == null || mediaIdOrUrl.isEmpty) return null;
    if (mediaIdOrUrl.startsWith('http://') || mediaIdOrUrl.startsWith('https://')) {
      return mediaIdOrUrl;
    }
    final decoded = await get('/media/presign-view', {'mediaId': mediaIdOrUrl});
    final viewUrl = map(decoded)['viewUrl']?.toString();
    if (viewUrl == null || viewUrl.isEmpty) return null;
    if (viewUrl.startsWith('http')) return viewUrl;
    return '$BASE_API${viewUrl.startsWith('/') ? viewUrl : '/$viewUrl'}';
  }
}
