import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';

class ChatService {
  static final connected = ValueNotifier(false);
  static final _events = StreamController<Map<String, dynamic>>.broadcast();
  static Stream<Map<String, dynamic>> get events => _events.stream;
  static StompClient? _client;
  static String? userId;
  static final _groups = <String>{};
  static int _generation = 0;

  static Future<void> connect() async {
    final generation = ++_generation;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null || token.isEmpty) return;
    var id = prefs.getString('userId');
    if (id == null || id.isEmpty) {
      final info = SocialApi.map(await SocialApi.get('/auth/my-info'));
      id = info['id']?.toString();
      if (id == null || id.isEmpty || generation != _generation) return;
      await prefs.setString('userId', id);
    }
    if (generation != _generation) return;
    userId = id;
    _client?.deactivate();
    connected.value = false;
    final api = SocialApi.uri('/ws/websocket');
    void offline() {
      if (generation == _generation) connected.value = false;
    }

    _client = StompClient(
      config: StompConfig(
        url: api
            .replace(scheme: api.scheme == 'https' ? 'wss' : 'ws')
            .toString(),
        connectionTimeout: const Duration(seconds: 12),
        stompConnectHeaders: {'Authorization': 'Bearer $token'},
        onConnect: (_) {
          if (generation != _generation) return;
          _client!.subscribe(
            destination: '/topic/messages/$id',
            callback: _receive,
          );
          for (final group in _groups) {
            _client!.subscribe(
              destination: '/topic/group-messages/$group',
              callback: _receive,
            );
          }
          connected.value = true;
        },
        onWebSocketDone: offline,
        onWebSocketError: (_) => offline(),
        onDisconnect: (_) => offline(),
        onStompError: (_) => offline(),
      ),
    )..activate();
  }

  static void subscribeGroup(String id) {
    if (int.tryParse(id) == null || !_groups.add(id)) return;
    if (connected.value) {
      _client!.subscribe(
        destination: '/topic/group-messages/$id',
        callback: _receive,
      );
    }
  }

  static void disconnect() {
    _generation++;
    _client?.deactivate();
    _client = null;
    connected.value = false;
    _groups.clear();
    userId = null;
  }

  static void _receive(StompFrame frame) {
    if (frame.body == null) return;
    try {
      final data = jsonDecode(frame.body!);
      if (data is Map<String, dynamic> && data['id'] is int) _events.add(data);
    } on FormatException {
      debugPrint('Không đọc được tin nhắn từ máy chủ.');
    }
  }

  static bool belongsTo(
    Map<String, dynamic> msg,
    String? me,
    String peer,
    bool group,
  ) {
    if (group) return msg['groupId']?.toString() == peer;
    if (me == null || msg['groupId'] != null) return false;
    return (msg['senderId'] == me && msg['receiverId'] == peer) ||
        (msg['senderId'] == peer && msg['receiverId'] == me);
  }

  static Future<void> send(
    String peer,
    bool group, {
    String text = '',
    String? mediaId,
    bool video = false,
  }) async {
    if (!connected.value || _client?.connected != true) {
      throw StateError('offline');
    }
    final ack = StreamIterator(
      events.where(
        (msg) =>
            belongsTo(msg, userId, peer, group) &&
            msg['senderId'] == userId &&
            (mediaId == null
                ? msg['type'] == 'TEXT' && msg['content'] == text
                : msg['contentMedia'] == mediaId),
      ),
    );
    try {
      _client!.send(
        destination: group ? '/app/group-chat' : '/app/chat',
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          if (group) 'groupId': peer else 'receiverId': peer,
          'type': mediaId == null
              ? 'TEXT'
              : video
              ? 'VIDEO'
              : 'IMAGE',
          'content': text,
          if (mediaId != null) 'contentMedia': mediaId,
        }),
      );
      await ack.moveNext().timeout(const Duration(seconds: 15));
    } finally {
      await ack.cancel();
    }
  }

  static Future<String> upload(File file, String peer) async {
    final size = await file.length();
    if (size == 0 || size > 25 * 1024 * 1024) {
      throw const FormatException('Chọn tệp từ 1 byte đến 25 MB.');
    }
    final mime = lookupMimeType(file.path);
    if (!const [
      'image/png',
      'image/jpeg',
      'image/webp',
      'image/gif',
      'video/mp4',
    ].contains(mime)) {
      throw const FormatException(
        'Chỉ hỗ trợ JPG, PNG, GIF, WebP và video MP4.',
      );
    }
    final response = await Dio().postUri(
      SocialApi.uri('/media/upload', {
        'contextType': 'CONVERSATION',
        'contextId': peer,
      }),
      data: FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          contentType: DioMediaType.parse(mime!),
        ),
      }),
      options: Options(
        headers: await SocialApi.headers(json: false),
        sendTimeout: const Duration(minutes: 2),
        receiveTimeout: const Duration(seconds: 45),
      ),
    );
    final id = SocialApi.map(response.data)['mediaId'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Không tải được tệp lên.');
    }
    return id;
  }
}
