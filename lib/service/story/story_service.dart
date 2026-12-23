import 'dart:convert';
import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

class StoryService {
  static Future<List<Map<String, dynamic>>> getStories() async {
    return SocialApi.list(await SocialApi.get('/stories'));
  }

  static Future<void> markViewed(String storyId) async {
    await SocialApi.post('/stories/$storyId/view');
  }

  static Future<Map<String, dynamic>> createVideoStory(
    PlatformFile file,
  ) async {
    final path = file.path;
    if (path == null || path.isEmpty) {
      throw const SocialApiException('Không đọc được file video', 0);
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$BASE_API/media/upload'),
    );
    request.headers.addAll(await SocialApi.headers(json: false));
    request.fields
      ..['contextType'] = 'STORY'
      ..['contextId'] = '';
    request.files.add(
      await http.MultipartFile.fromPath('file', path, filename: file.name),
    );

    final response = await request.send().timeout(SocialApi.requestTimeout);
    final body = await response.stream.bytesToString();
    dynamic decoded;
    try {
      decoded = body.isEmpty ? null : jsonDecode(body);
    } catch (_) {
      decoded = null;
    }
    if (response.statusCode >= 400 ||
        decoded is! Map ||
        decoded['success'] != true) {
      final message = decoded is Map ? decoded['message'] : null;
      throw SocialApiException(
        '${message ?? 'Tải video story thất bại'}',
        response.statusCode,
      );
    }

    final data = SocialApi.map(decoded);
    final mediaId = data['mediaId']?.toString();
    if (mediaId == null || mediaId.isEmpty) {
      throw const SocialApiException('Server không trả mediaId', 0);
    }

    final storyResponse = await SocialApi.post(
      '/stories/video',
      body: {'mediaId': mediaId},
    );
    return SocialApi.map(storyResponse);
  }

  static Future<PlatformFile?> pickVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      withData: false,
    );
    return result?.files.single;
  }
}
