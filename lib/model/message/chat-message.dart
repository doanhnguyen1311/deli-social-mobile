class ChatMessage {
  final int? id;
  final String content;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String receiverName;
  final String status;
  final String type; // TEXT hoặc IMAGE
  final String? timestamp;
  final String? contentMedia; // Các mediaIds cách nhau bởi dấu phẩy

  ChatMessage({
    this.id,
    required this.content,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.receiverName,
    required this.status,
    required this.type,
    this.timestamp,
    this.contentMedia,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'],
      content: json['content'] ?? '',
      senderId: json['senderId'] ?? '',
      senderName: json['senderName'] ?? '',
      receiverId: json['receiverId'] ?? '',
      receiverName: json['receiverName'] ?? '',
      status: json['status'] ?? 'SENT',
      type: json['type'] ?? 'TEXT',
      timestamp: json['timestamp'],
      contentMedia: json['contentMedia'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'content': content,
      'senderId': senderId,
      'senderName': senderName,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'status': status,
      'type': type,
      'timestamp': timestamp,
      'contentMedia': contentMedia,
    };
  }
}