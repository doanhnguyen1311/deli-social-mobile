import 'dart:async';
import 'dart:convert';
import 'package:deli_social_mobile/dto/response/APIResponse.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const _requestTimeout = Duration(seconds: 15);

  static APIResponse<dynamic> _failure(String message, int statusCode) =>
      APIResponse(data: null, message: message, statusCode: statusCode, success: false);

  static Map<String, dynamic> _body(http.Response response) {
    if (response.bodyBytes.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    return decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
  }

  /// Auto-login với token lưu sẵn
  static Future<APIResponse<dynamic>> autoLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        return _failure("Không tìm thấy token, vui lòng đăng nhập lại", 401);
      }

      final res = await http.post(
        Uri.parse('$BASE_API/auth/auto-login'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(_requestTimeout);

      final resBody = _body(res);

      if (res.statusCode != 200) {
        return _failure('${resBody['message'] ?? 'Lỗi server'}', res.statusCode);
      }

      return APIResponse(
        data: resBody['data'],
        message: resBody['message'] ?? 'Thành công',
        statusCode: res.statusCode,
        success: resBody['success'] ?? false,
      );
    } on TimeoutException {
      return _failure('Kết nối hết thời gian chờ', 408);
    } on http.ClientException catch (e) {
      return _failure("Lỗi kết nối mạng: ${e.message}", 0);
    } on FormatException catch (e) {
      return _failure("Lỗi định dạng dữ liệu từ server: ${e.message}", 0);
    } catch (e, st) {
      debugPrint("autoLogin error: $e\n$st");
      return _failure("Lỗi không xác định: $e", 500);
    }
  }

  /// Login với username/password
  static Future<APIResponse<dynamic>> login(
    String username,
    String password, {
    String? mfaCode,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$BASE_API/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
          if (mfaCode != null && mfaCode.trim().isNotEmpty) 'mfaCode': mfaCode.trim(),
        }),
      ).timeout(_requestTimeout);

      if (response.statusCode != 200) {
        // cố gắng lấy message server trả về
        String serverMsg = '';
        try {
          final resBody = jsonDecode(response.body);
          serverMsg = resBody['message'] ?? '';
        } catch (_) {}
        return _failure(serverMsg.isEmpty ? 'Lỗi server' : serverMsg, response.statusCode);
      }

      final responseBody = _body(response);

      final loginData = responseBody['data'];
      final token = loginData is Map ? loginData['token']?.toString() : null;
      if (responseBody['success'] == true && token != null && token.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token);
        try {
          final info = await http.get(
            Uri.parse('$BASE_API/auth/my-info'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${responseBody['data']['token']}',
            },
          ).timeout(_requestTimeout);
          final infoBody = _body(info);
          final user = infoBody['data'];
          if (user is Map) {
            await prefs.setString('userId', '${user['id'] ?? ''}');
            final profile = user['profile'];
            await prefs.setString(
              'userName',
              profile is Map && profile['fullName'] != null
                  ? '${profile['fullName']}'
                  : '${user['username'] ?? username}',
            );
          }
        } catch (_) {}
      }

      return APIResponse(
        data: responseBody['data'],
        message: responseBody['message'] ?? 'Thành công',
        statusCode: response.statusCode,
        success: responseBody['success'] ?? false,
      );
    } on TimeoutException {
      return _failure('Kết nối hết thời gian chờ', 408);
    } on http.ClientException catch (e) {
      return _failure("Lỗi kết nối mạng: ${e.message}", 0);
    } on FormatException catch (e) {
      return APIResponse(
        data: null,
        message: "Lỗi định dạng dữ liệu từ server: ${e.message}",
        statusCode: 0,
        success: false,
      );
    } catch (e, st) {
      debugPrint("login error: $e\n$st");
      return APIResponse(
        data: null,
        message: "Lỗi không xác định: $e",
        statusCode: 500,
        success: false,
      );
    }
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    try {
      await http.post(
        Uri.parse('$BASE_API/auth/logout'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(_requestTimeout);
    } catch (_) {
      // Vẫn xóa session local để user thoát được khi backend/cookie logout không khả dụng trên mobile.
    }

    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('userName');
  }
}
