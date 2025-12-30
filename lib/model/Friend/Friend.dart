class Friend {
  final String id;
  final String name;
  final String? address;
  final String? avatar;

  Friend({
    required this.id,
    required this.name,
    this.address,
    this.avatar,
  });

  // Đảm bảo đoạn code này tồn tại trong file class Friend
  // Dùng 'factory' (khuyên dùng) HOẶC 'static' đều được.
  factory Friend.fromJson(Map<String, dynamic> json) {
    return Friend(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      address: json['address'],
      avatar: json['avatar'],
    );
  }
}