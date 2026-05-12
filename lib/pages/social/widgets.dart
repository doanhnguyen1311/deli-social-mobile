import 'package:flutter/material.dart';

class SocialPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  const SocialPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xDD21182F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;
  final IconData icon;

  const SectionTitle({
    super.key,
    required this.title,
    required this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.pinkAccent, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const EmptyState({super.key, required this.message, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white38, size: 48),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade300),
            ),
          ],
        ),
      ),
    );
  }
}

String displayName(
  Map<String, dynamic>? user, [
  String fallback = 'Người dùng',
]) {
  if (user == null) return fallback;
  final profile = user['profile'];
  if (profile is Map && '${profile['fullName'] ?? ''}'.trim().isNotEmpty) {
    return profile['fullName'].toString();
  }
  for (final key in [
    'fullName',
    'userName',
    'name',
    'username',
    'senderName',
    'receiverName',
    'groupName',
    'lastMessageSenderName',
    'email',
    'phoneNumber',
  ]) {
    final value = user[key]?.toString();
    if (value != null && value.trim().isNotEmpty) return value;
  }
  final userProfile = user['userProfile'];
  if (userProfile is Map) {
    final nestedName = displayName(Map<String, dynamic>.from(userProfile), '');
    if (nestedName.trim().isNotEmpty) return nestedName;
  }
  final account = user['account'];
  if (account is Map) {
    final nestedName = displayName(Map<String, dynamic>.from(account), '');
    if (nestedName.trim().isNotEmpty) return nestedName;
  }
  return fallback;
}

String conversationTitle(Map<String, dynamic> item, String? currentUserId) {
  final userName = item['userName']?.toString();
  if (userName != null && userName.trim().isNotEmpty) return userName;

  final senderId =
      item['senderId']?.toString() ?? item['lastMessageSenderId']?.toString();
  final receiverId =
      item['receiverId']?.toString() ??
      item['lastMessageReceiverId']?.toString();
  final senderName = item['senderName']?.toString();
  final receiverName = item['receiverName']?.toString();

  if (currentUserId != null &&
      senderId == currentUserId &&
      receiverName != null &&
      receiverName.trim().isNotEmpty) {
    return receiverName;
  }
  if (currentUserId != null &&
      receiverId == currentUserId &&
      senderName != null &&
      senderName.trim().isNotEmpty) {
    return senderName;
  }

  return displayName(item);
}

String initials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final first = String.fromCharCode(parts.first.runes.first);
  final last = parts.length > 1
      ? String.fromCharCode(parts.last.runes.first)
      : '';
  return '$first$last'.toUpperCase();
}

String timeLabel(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  final diff = DateTime.now().difference(parsed.toLocal());
  if (diff.inMinutes < 1) return 'Vừa xong';
  if (diff.inHours < 1) return '${diff.inMinutes} phút trước';
  if (diff.inDays < 1) return '${diff.inHours} giờ trước';
  if (diff.inDays < 7) return '${diff.inDays} ngày trước';
  return '${parsed.day}/${parsed.month}/${parsed.year}';
}
