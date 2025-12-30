import 'dart:convert';

import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:deli_social_mobile/api/response/APIResponse.dart';
import 'package:deli_social_mobile/model/Friend/Friend.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class FriendService {
  // Hàm lấy danh sách bạn bè theo mẫu getInfo
  static Future<APIResponse<List<Friend>>> getFriends() async {
    try {
      // 1. Lấy token từ SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return APIResponse(
          data: null, // Không có data
          message: 'Token not found. Please login again.',
          statusCode: 401,
          success: false,
        );
      }
      final response = await http.get(
        Uri.parse('$BASE_API/relationship/friends'),
        headers: {
          'Content-Type': 'application/json',
          'accept': 'application/json', 
          'Authorization': 'Bearer $token',
          'accept-language': 'vi;q=0.8,en-US,en;q=0.9',
        },
      );

      // 3. Xử lý phản hồi
      // Dùng utf8.decode để đảm bảo hiển thị đúng tiếng Việt
      final responseBody = jsonDecode(utf8.decode(response.bodyBytes));

      List<Friend> friendsList = [];

      // Kiểm tra xem request có thành công và 'data' có phải là List không
      if (response.statusCode == 200 &&
          responseBody['success'] == true &&
          responseBody['data'] is List) {

        // Parse mảng JSON thành List<Friend>
        friendsList = (responseBody['data'] as List)
            .map((itemJson) => Friend.fromJson(itemJson))
            .toList();
      }

      // 4. Trả về kết quả bọc trong APIResponse
      return APIResponse<List<Friend>>(
        data: friendsList, // Dữ liệu là một danh sách
        message: responseBody['message'] ?? (response.statusCode == 200 ? 'Success' : 'Unknown error'),
        statusCode: response.statusCode,
        success: response.statusCode == 200 && responseBody['success'] == true,
      );

    } catch (e) {
      // 5. Xử lý lỗi mạng hoặc lỗi parse JSON
      return APIResponse(
        data: null,
        message: 'Network error or parsing error: $e',
        statusCode: 500,
        success: false,
      );
    }
  }

  static Future<APIResponse<List<Friend>>> getSuggestions() async {
    try {
      // 1. Lấy Token
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        return APIResponse(
          data: null,
          message: 'Token not found. Please login again.',
          statusCode: 401,
          success: false,
        );
      }

      // 2. Gọi API GET
      final url = Uri.parse('$BASE_API/relationship/suggestions');
      
      final response = await http.get(
        url,
        headers: {
          // Các header quan trọng trích xuất từ curl của bạn
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          // Header này rất quan trọng để server biết ưu tiên trả về tiếng Việt
          'accept-language': 'vi;q=0.8,en-US,en;q=0.9', 
        },
      );

      // 3. Xử lý phản hồi
      // Sử dụng utf8.decode(response.bodyBytes) để đảm bảo không bị lỗi font tiếng Việt
      final responseBody = jsonDecode(utf8.decode(response.bodyBytes));

      List<Friend> suggestionList = [];

      if (response.statusCode == 200 &&
          responseBody['success'] == true &&
          responseBody['data'] is List) {
        
        // Chúng ta tái sử dụng model Friend vì cấu trúc dữ liệu người dùng trả về thường giống nhau
        suggestionList = (responseBody['data'] as List)
            .map((itemJson) => Friend.fromJson(itemJson))
            .toList();
      }

      return APIResponse<List<Friend>>(
        data: suggestionList,
        message: responseBody['message'] ?? (response.statusCode == 200 ? 'Success' : 'Unknown error'),
        statusCode: response.statusCode,
        success: response.statusCode == 200 && responseBody['success'] == true,
      );

    } catch (e) {
      // Xử lý lỗi mạng hoặc lỗi parse JSON
      return APIResponse(
        data: null,
        message: 'Network error: $e',
        statusCode: 500,
        success: false,
      );
    }
  }

  // ==================== HÀM MỚI 1: Lấy số lượng bạn chung ====================
  // Method: GET
  // URL: /relationship/mutual-friends/count?selfId=...&targetId=...
  static Future<APIResponse<int>> getMutualFriendsCount(String targetId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      // GIẢ ĐỊNH: Bạn đã lưu userId khi đăng nhập
      final selfId = prefs.getString('userId'); 

      if (token == null || selfId == null) {
        return APIResponse(
          data: 0, message: 'Token or User ID not found', statusCode: 401, success: false
        );
      }

      // Xây dựng URL với query parameters
      final uri = Uri.parse('$BASE_API/relationship/mutual-friends/count').replace(queryParameters: {
        'selfId': selfId,
        'targetId': targetId,
      });

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10)); // Luôn có timeout

      final responseBody = jsonDecode(utf8.decode(response.bodyBytes));

      int count = 0;
      if (response.statusCode == 200 && responseBody['success'] == true) {
        // API trả về data là một số nguyên (int)
        count = responseBody['data'] ?? 0;
      }

      return APIResponse<int>(
        data: count,
        message: responseBody['message'] ?? '',
        statusCode: response.statusCode,
        success: response.statusCode == 200 && responseBody['success'] == true,
      );

    } catch (e) {
      return APIResponse(data: 0, message: 'Error: $e', statusCode: 500, success: false);
    }
  }

  // ==================== HÀM MỚI 2: Gửi lời mời kết bạn ====================
  // Method: POST
  // URL: /relationship/request?toUserId=...
  static Future<APIResponse<void>> sendFriendRequest(String toUserId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) {
        return APIResponse(data: null, message: 'Token not found', statusCode: 401, success: false);
      }

       // Xây dựng URL với query parameter
      final uri = Uri.parse('$BASE_API/relationship/request').replace(queryParameters: {
        'toUserId': toUserId,
      });

      // Curl cho thấy đây là POST request không có body (content-length: 0)
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));

      final responseBody = jsonDecode(utf8.decode(response.bodyBytes));

      return APIResponse<void>(
        data: null, // Không cần data trả về
        message: responseBody['message'] ?? '',
        statusCode: response.statusCode,
        // Kiểm tra success dựa trên status code 200 (hoặc 201 tùy server) và body success
        success: (response.statusCode == 200 || response.statusCode == 201) && responseBody['success'] == true,
      );

    } catch (e) {
      return APIResponse(data: null, message: 'Error: $e', statusCode: 500, success: false);
    }
  }
}