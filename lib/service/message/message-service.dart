
import 'dart:convert';
import 'dart:io';

import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:deli_social_mobile/model/message/chat-message.dart';
import 'package:deli_social_mobile/model/message/message-display.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class ChatService {

  static Future<List<MessageDisplay>> getMessages(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final currentUserId = prefs.getString('userId');

      final response = await http.get(
        Uri.parse('$BASE_API/api/messages/private-messages/$userId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data['data'] != null && data['data'] is List) {
          List<MessageDisplay> messages = [];

          for (var msgJson in data['data']) {
            final msg = ChatMessage.fromJson(msgJson);
            List<String> mediaUrls = [];

            // Nếu là IMAGE và có contentMedia
            if (msg.type == 'IMAGE' && msg.contentMedia != null) {
              final mediaIds = msg.contentMedia!.split(',');
              for (var mediaId in mediaIds) {
                try {
                  final url = await presignView(mediaId.trim());
                  if (url.isNotEmpty) mediaUrls.add(url);
                } catch (e) {
                  print('Error getting media URL: $e');
                }
              }
            }

            messages.add(
              MessageDisplay(
                id: msg.id,
                text: msg.type == 'TEXT' ? msg.content : '',
                isMe: msg.senderId == currentUserId,
                timestamp: msg.timestamp,
                mediaUrls: mediaUrls,
                type: msg.type,
              ),
            );
          }

          return messages.reversed.toList();
        }
      }
      return [];
    } catch (e) {
      print('Error fetching messages: $e');
      return [];
    }
  }

  // Lấy tin nhắn cũ hơn
  static Future<List<MessageDisplay>> getMessagesBefore(
    String userId,
    int beforeId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final currentUserId = prefs.getString('userId');

      final response = await http.get(
        Uri.parse(
          '$BASE_API/api/messages/private-messages-before/$userId?before=$beforeId',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data['data'] != null && data['data'] is List) {
          List<MessageDisplay> messages = [];

          for (var msgJson in data['data']) {
            final msg = ChatMessage.fromJson(msgJson);
            List<String> mediaUrls = [];

            if (msg.type == 'IMAGE' && msg.contentMedia != null) {
              final mediaIds = msg.contentMedia!.split(',');
              for (var mediaId in mediaIds) {
                try {
                  final url = await presignView(mediaId.trim());
                  if (url.isNotEmpty) mediaUrls.add(url);
                } catch (e) {
                  print('Error getting media URL: $e');
                }
              }
            }

            messages.add(
              MessageDisplay(
                id: msg.id,
                text: msg.type == 'TEXT' ? msg.content : '',
                isMe: msg.senderId == currentUserId,
                timestamp: msg.timestamp,
                mediaUrls: mediaUrls,
                type: msg.type,
              ),
            );
          }

          return messages.reversed.toList();
        }
      }
      return [];
    } catch (e) {
      print('Error fetching old messages: $e');
      return [];
    }
  }

  // Lấy presigned URL để xem ảnh
  static Future<String> presignView(String mediaId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.post(
        Uri.parse('$BASE_API/media/presign-view'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'mediaId': mediaId}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data']['viewUrl'] ?? '';
      }
      return '';
    } catch (e) {
      print('Error getting presign view URL: $e');
      return '';
    }
  }

  // Upload ảnh và trả về mediaId
  static Future<String?> uploadImage(File imageFile, String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final fileName = imageFile.path.split('/').last;

      // 1. Lấy presigned upload URL
      final presignResponse = await http.post(
        Uri.parse('$BASE_API/media/presign-upload').replace(
          queryParameters: {
            'originalFilename': fileName,
            'contentType': 'image/jpeg',
            'contextType': 'CONVERSATION',
            'userId': userId,
            'contextId': userId,
          },
        ),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (presignResponse.statusCode != 200) return null;

      final presignData = jsonDecode(presignResponse.body);
      final mediaId = presignData['data']['mediaId'];
      final uploadUrl = presignData['data']['uploadUrl'];

      // 2. Upload file lên S3
      final bytes = await imageFile.readAsBytes();
      final uploadResponse = await http.put(
        Uri.parse(uploadUrl),
        body: bytes,
        headers: {'Content-Type': 'image/jpeg'},
      );

      if (uploadResponse.statusCode == 200) {
        return mediaId;
      }
      return null;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }
}