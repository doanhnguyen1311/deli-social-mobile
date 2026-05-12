import 'dart:convert';
import 'package:deli_social_mobile/dto/response/APIResponse.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  /// Auto-login với token lưu sẵn
  static Future<APIResponse<dynamic>> autoLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return APIResponse(
          message: "Không tìm thấy token, vui lòng đăng nhập lại",
          statusCode: 401,
          success: false,
        );
      }

      final res = await http.post(
        Uri.parse('$BASE_API/auth/auto-login'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final resBody = jsonDecode(res.body);

      if (res.statusCode != 200) {
        return APIResponse(
          message: resBody['message'] ?? 'Lỗi server',
          statusCode: res.statusCode,
          success: false,
        );
      }

      return APIResponse(
        data: resBody['data'],
        message: resBody['message'] ?? 'Thành công',
        statusCode: res.statusCode,
        success: resBody['success'] ?? false,
      );
    } on http.ClientException catch (e) {
      return APIResponse(
        message: "Lỗi kết nối mạng: ${e.message}",
        statusCode: 0,
        success: false,
      );
    } on FormatException catch (e) {
      return APIResponse(
        message: "Lỗi định dạng dữ liệu từ server: ${e.message}",
        statusCode: 0,
        success: false,
      );
    } catch (e, st) {
      debugPrint("autoLogin error: $e\n$st");
      return APIResponse(
        message: "Lỗi không xác định: $e",
        statusCode: 500,
        success: false,
      );
    }
  }

  /// Login với username/password
  static Future<APIResponse<dynamic>> login(
    String username,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$BASE_API/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );

      if (response.statusCode != 200) {
        // cố gắng lấy message server trả về
        String serverMsg = '';
        try {
          final resBody = jsonDecode(response.body);
          serverMsg = resBody['message'] ?? '';
        } catch (_) {}
        return APIResponse(
          data: null,
          message: "Lỗi server: $serverMsg",
          statusCode: response.statusCode,
          success: false,
        );
      }

      final responseBody = jsonDecode(response.body);

      if (responseBody['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', responseBody['data']['token']);
        try {
          final info = await http.get(
            Uri.parse('$BASE_API/auth/my-info'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${responseBody['data']['token']}',
            },
          );
          final infoBody = jsonDecode(utf8.decode(info.bodyBytes));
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
    } on http.ClientException catch (e) {
      return APIResponse(
        data: null,
        message: "Lỗi kết nối mạng: ${e.message}",
        statusCode: 0,
        success: false,
      );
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
      );
    } catch (_) {
      // Vẫn xóa session local để user thoát được khi backend/cookie logout không khả dụng trên mobile.
    }

    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('userName');
  }
}
