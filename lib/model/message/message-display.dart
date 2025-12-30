class MessageDisplay {
  final int? id;
  final String text;
  final bool isMe;
  final String? timestamp;
  final List<String> mediaUrls;
  final String type;

  MessageDisplay({
    this.id,
    required this.text,
    required this.isMe,
    this.timestamp,
    required this.mediaUrls,
    required this.type,
  });
}