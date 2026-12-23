import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

typedef AppUpdateInfo = ({String version, String url, int size, String digest});

class AppUpdateService {
  static const _repo = 'doanhnguyen1311/deli-social-mobile';
  static const _channel = MethodChannel('deli_social/update');
  static final _http = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'User-Agent': 'DeliSocial-Android'},
    ),
  );

  static Future<AppUpdateInfo?> check() async {
    final current = await _channel.invokeMethod<String>('version');
    final response = await _http.get(
      'https://api.github.com/repos/$_repo/releases/latest',
    );
    return parseRelease(response.data, current ?? '');
  }

  static AppUpdateInfo? parseRelease(dynamic payload, String current) {
    if (payload is! Map ||
        payload['draft'] == true ||
        payload['prerelease'] == true) {
      throw const FormatException();
    }
    final tag = payload['tag_name'];
    if (tag is! String || !tag.startsWith('Deli-Social-v')) {
      throw const FormatException();
    }
    List<int> parts(String value) {
      if (!RegExp(r'^\d{1,9}\.\d{1,9}(?:\.\d{1,9})?$').hasMatch(value)) {
        throw const FormatException();
      }
      return [...value.split('.').map(int.parse), 0];
    }

    final remote = parts(tag.substring('Deli-Social-v'.length));
    final local = parts(current);
    for (var i = 0; i < 3; i++) {
      if (remote[i] > local[i]) break;
      if (remote[i] < local[i] || i == 2) return null;
    }
    final url = 'https://github.com/$_repo/releases/download/$tag/$tag.apk';
    final assets = payload['assets'];
    if (assets is List) {
      for (final item in assets.whereType<Map>()) {
        final size = item['size'];
        final digest = item['digest'];
        if (item['browser_download_url'] == url &&
            size is int &&
            size > 0 &&
            digest is String &&
            RegExp(r'^sha256:[a-f0-9]{64}$').hasMatch(digest)) {
          return (
            version: remote.take(3).join('.'),
            url: url,
            size: size,
            digest: digest,
          );
        }
      }
    }
    throw const FormatException();
  }

  static Future<void> downloadAndInstall(
    AppUpdateInfo update,
    void Function(int) progress,
  ) async {
    final path = await _channel.invokeMethod<String>('prepare');
    if (path == null) {
      throw PlatformException(
        code: 'PERMISSION',
        message: 'Cần cho phép Deli Social cài ứng dụng để cập nhật.',
      );
    }
    final file = File(path);
    await file.parent.create(recursive: true);
    await _http.download(
      update.url,
      path,
      onReceiveProgress: (bytes, _) {
        progress(bytes * 100 ~/ update.size);
      },
    );
    if (await file.length() != update.size ||
        'sha256:${await sha256.bind(file.openRead()).first}' != update.digest) {
      await file.delete();
      throw const FormatException();
    }
    await _channel.invokeMethod<void>('installApk', {
      'version': update.version,
    });
  }
}
