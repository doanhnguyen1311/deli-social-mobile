import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:deli_social_mobile/dto/response/APIResponse.dart';
import 'package:deli_social_mobile/model/User.dart';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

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

      await prefs.setString('userId', responseBody['data']['id']);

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

  static Future<APIResponse<dynamic>> getImageById(String imageId) async {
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
        Uri.parse('$BASE_API/media/presign-view?mediaId=$imageId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final responseBody = jsonDecode(response.body);
      String url = responseBody['data']['viewUrl'];

      return APIResponse(
        data: url,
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

  static Future<APIResponse> presignUpload(
    String contextType,
    File image,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final extension = image.path.split('.').last.toLowerCase();
      final mimeType = _getMimeTypeFromExtension(extension);

      const uuid = Uuid();
      final String randomId = uuid.v4();

      final presignUrl =
          '$BASE_API/media/presign-upload'
          '?originalFilename=$randomId'
          '&contextType=$contextType'
          '&contentType=$mimeType'
          '&userId='
          '&contextId=';

      debugPrint('🔍 PRESIGN DEBUG');
      debugPrint('📌 URL: $presignUrl');
      debugPrint('📌 ContentType gửi: $mimeType');

      final response = await http.post(
        Uri.parse(presignUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('📌 Response Status: ${response.statusCode}');
      debugPrint('📌 Response Body: ${response.body}');

      final responseBody = jsonDecode(response.body);

      if (!responseBody['success']) {
        return APIResponse(
          message: responseBody['message'] ?? '',
          statusCode: response.statusCode,
          success: false,
        );
      }

      final uploadUrl = responseBody['data']['uploadUrl'];
      debugPrint('✅ PRESIGNED URL: $uploadUrl');
      debugPrint('✅ MediaId: ${responseBody['data']['mediaId']}');

      return APIResponse(
        message: responseBody['message'],
        statusCode: responseBody['statusCode'],
        data: responseBody['data'],
        success: true,
      );
    } catch (e, stackTrace) {
      debugPrint('❌ Presign Exception: $e');
      debugPrint('📌 StackTrace: $stackTrace');
      return APIResponse(
        message: 'Exception: $e',
        statusCode: 500,
        success: false,
      );
    }
  }

  static Future<APIResponse> uploadImageToS3(String url, File image) async {
    try {
      if (!await image.exists()) {
        return APIResponse(
          message: 'File không tồn tại',
          statusCode: 400,
          success: false,
        );
      }

      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) {
        return APIResponse(
          message: 'File rỗng',
          statusCode: 400,
          success: false,
        );
      }

      final extension = image.path.split('.').last.toLowerCase();
      final mimeType = _getMimeTypeFromExtension(extension);
      final uri = Uri.parse(url);
      final request = http.Request('PUT', uri);

      request.headers['Content-Type'] = mimeType;

      request.bodyBytes = bytes;

      final curlCommand = _generateCurlCommand(
        url: url,
        headers: request.headers,
        filePath: image.path,
        mimeType: mimeType,
      );
      final streamedResponse = await request.send().timeout(
        Duration(seconds: 30),
        onTimeout: () => throw TimeoutException('Upload timeout'),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 200 && response.statusCode != 201) {
        debugPrint('⚠️ Response Headers:');
        response.headers.forEach((key, value) {
          debugPrint('   $key: $value');
        });
        debugPrint('⚠️ Response Body:');
        debugPrint(response.body);
      }
      debugPrint('');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return APIResponse(
          message: 'Upload Success',
          statusCode: response.statusCode,
          success: true,
        );
      }

      String errorMessage;
      if (response.statusCode == 403) {
        if (response.body.contains('SignatureDoesNotMatch')) {
          errorMessage =
              '❌ 403 SignatureDoesNotMatch!\n'
              'Backend cần ký URL với x-amz-content-sha256: UNSIGNED-PAYLOAD';
        } else if (response.body.contains('RequestTimeTooSkewed')) {
          errorMessage =
              '❌ 403 RequestTimeTooSkewed\n'
              'Đồng hồ điện thoại sai lệch';
        } else {
          errorMessage = '❌ 403 Forbidden';
        }
      } else {
        errorMessage = '${response.statusCode} ${response.reasonPhrase}';
      }

      return APIResponse(
        message: errorMessage,
        statusCode: response.statusCode,
        success: false,
      );
    } catch (e, stackTrace) {
      debugPrint('❌ Upload Exception: $e');
      debugPrint('📌 StackTrace: $stackTrace');
      return APIResponse(
        message: 'Exception: $e',
        statusCode: 500,
        success: false,
      );
    }
  }

  static String _generateCurlCommand({
    required String url,
    required Map<String, String> headers,
    required String filePath,
    required String mimeType,
  }) {
    final buffer = StringBuffer();

    buffer.writeln('curl -X PUT \\');

    headers.forEach((key, value) {
      buffer.writeln('  -H "$key: $value" \\');
    });

    buffer.writeln('  --data-binary "@$filePath" \\');
    buffer.write('  "$url"');

    return buffer.toString();
  }

  static String _getMimeTypeFromExtension(String ext) {
    const mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
      'bmp': 'image/bmp',
      'svg': 'image/svg+xml',
    };
    return mimeTypes[ext] ?? 'image/jpeg';
  }

  static Future<APIResponse> updateAvatar(String mediaId, String type) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.patch(
      Uri.parse('$BASE_API/accounts/avatar'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'mediaId': mediaId, 'type': type}),
    );

    final responseBody = jsonDecode(response.body);

    if (!responseBody['success']) {
      return APIResponse(
        message: responseBody['message'] ?? '',
        statusCode: response.statusCode,
        success: false,
      );
    }

    return APIResponse(
      message: responseBody['message'],
      statusCode: responseBody['statusCode'],
      data: responseBody['data'],
      success: true,
    );
  }
}
