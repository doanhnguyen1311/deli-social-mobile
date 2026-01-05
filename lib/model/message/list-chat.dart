class ListChat {
  final String id;
  final String name;
  final String avatar;
  final String lastMessage;
  final String time;
  final int unread;
  final bool? isOnline;
  final bool? isVerified;

  ListChat({
    required this.id,
    required this.name,
    required this.avatar,
    required this.lastMessage,
    required this.time,
    required this.unread,
    this.isOnline,
    this.isVerified,
  });
}
