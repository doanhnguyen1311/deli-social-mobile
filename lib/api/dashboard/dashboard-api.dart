import 'dart:convert';
import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:deli_social_mobile/api/response/APIResponse.dart';
import 'package:deli_social_mobile/model/User.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class DashboardService {
  static Future<APIResponse<User>> getInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return APIResponse(
          data: null,
          message: 'Token not found',
          statusCode: 401,
          success: false,
        );
      }

      final response = await http.get(
        Uri.parse('$BASE_API/auth/my-info'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final responseBody = jsonDecode(response.body);

      User user = User.fromJson(responseBody['data']);

      return APIResponse(
        data: user,
        message: responseBody['message'] ?? '',
        statusCode: response.statusCode,
        success: responseBody['success'] == true,
      );
    } catch (e) {
      return APIResponse(
        data: null,
        message: 'Network error: $e',
        statusCode: 500,
        success: false,
      );
    }
  }
}
