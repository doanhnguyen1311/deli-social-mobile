import 'dart:io';
import 'package:deli_social_mobile/service/message/message-service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'private thread accepts both directions and excludes unrelated messages',
    () {
      bool matches(Map<String, dynamic> msg) =>
          ChatService.belongsTo(msg, 'me', 'peer', false);
      expect(matches({'senderId': 'me', 'receiverId': 'peer'}), isTrue);
      expect(matches({'senderId': 'peer', 'receiverId': 'me'}), isTrue);
      expect(matches({'senderId': 'peer', 'receiverId': 'other'}), isFalse);
      expect(
        matches({'senderId': 'me', 'receiverId': 'peer', 'groupId': 9}),
        isFalse,
      );
    },
  );

  test('group thread only receives messages for that group', () {
    bool matches(Map<String, dynamic> msg) =>
        ChatService.belongsTo(msg, 'me', '9', true);
    expect(matches({'groupId': 9}), isTrue);
    expect(matches({'groupId': 8}), isFalse);
    expect(matches({'receiverId': '9'}), isFalse);
  });

  test('offline send reports failure', () async {
    await expectLater(
      ChatService.send('peer', false, text: 'test'),
      throwsStateError,
    );
  });

  test('empty or unsupported files rejected before upload', () async {
    final dir = await Directory.systemTemp.createTemp('deli-chat-');
    addTearDown(() => dir.delete(recursive: true));
    final empty = await File('${dir.path}/empty.png').create();
    final invalid = await File('${dir.path}/test.txt').writeAsString('text');
    for (final file in [empty, invalid]) {
      await expectLater(
        ChatService.upload(file, 'peer'),
        throwsFormatException,
      );
    }
  });
}
