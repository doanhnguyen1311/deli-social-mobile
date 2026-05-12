import 'dart:convert';

import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<Map<String, dynamic>> _privateConversations = [];
  List<Map<String, dynamic>> _groupConversations = [];
  bool _loading = true;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) setState(() => _currentUserId = prefs.getString('userId'));
    });
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await Future.wait([
        SocialApi.get('/api/messages/conversations'),
        SocialApi.get('/api/messages/group-conversations'),
      ]);
      if (!mounted) return;
      setState(() {
        _privateConversations = SocialApi.list(res[0]);
        _groupConversations = SocialApi.list(res[1]);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openPrivate(Map<String, dynamic> item) {
    final id =
        (item['userId'] ?? item['id'] ?? item['receiverId'] ?? item['senderId'])
            ?.toString();
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatThreadPage(
          title: conversationTitle(item, _currentUserId),
          id: id,
          isGroup: false,
        ),
      ),
    );
  }

  void _openGroup(Map<String, dynamic> item) {
    final id = (item['groupId'] ?? item['id'])?.toString();
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatThreadPage(
          title: '${item['groupName'] ?? item['name'] ?? 'Nhóm'}',
          id: id,
          isGroup: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          TabBar(
            controller: _tabs,
            indicatorColor: Colors.pinkAccent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(text: 'Riêng tư'),
              Tab(text: 'Nhóm'),
            ],
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.pinkAccent),
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _list(_privateConversations, _openPrivate),
                      _list(_groupConversations, _openGroup),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _list(
    List<Map<String, dynamic>> items,
    void Function(Map<String, dynamic>) open,
  ) {
    if (items.isEmpty) {
      return const EmptyState(
        message: 'Chưa có cuộc trò chuyện',
        icon: Icons.forum_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return SocialPanel(
            child: ListTile(
              onTap: () => open(item),
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: Colors.pinkAccent,
                child: Text(initials(conversationTitle(item, _currentUserId))),
              ),
              title: Text(
                conversationTitle(item, _currentUserId),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                '${item['lastMessage'] ?? item['content'] ?? ''}',
                style: const TextStyle(color: Colors.white60),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: item['unreadCount'] == null || item['unreadCount'] == 0
                  ? null
                  : CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.redAccent,
                      child: Text(
                        '${item['unreadCount']}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

class ChatThreadPage extends StatefulWidget {
  final String title;
  final String id;
  final bool isGroup;

  const ChatThreadPage({
    super.key,
    required this.title,
    required this.id,
    required this.isGroup,
  });

  @override
  State<ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<ChatThreadPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  String? _currentUserId;
  String? _currentUserName;
  StompClient? _stomp;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _stomp?.deactivate();
    super.dispose();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('userId');
    _currentUserName = prefs.getString('userName') ?? 'Mobile user';
    await _load();
    _connect();
  }

  Future<void> _load() async {
    final path = widget.isGroup
        ? '/api/messages/group/${widget.id}'
        : '/api/messages/private-message/${widget.id}';
    try {
      final decoded = await SocialApi.get(path);
      if (!mounted) return;
      setState(() => _messages = SocialApi.list(decoded));
      if (widget.isGroup) {
        await SocialApi.post('/api/messages/group/${widget.id}/mark-read');
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    } catch (_) {}
  }

  void _connect() async {
    final token = await SocialApi.token();
    final wsBase = SocialApi.uri('/ws')
        .toString()
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    _stomp = StompClient(
      config: StompConfig(
        url: wsBase,
        stompConnectHeaders: token == null
            ? const {}
            : {'Authorization': 'Bearer $token'},
        webSocketConnectHeaders: token == null
            ? const {}
            : {'Authorization': 'Bearer $token'},
        onConnect: (StompFrame frame) {
          final userId = _currentUserId;
          if (userId == null) return;
          _stomp?.subscribe(
            destination: widget.isGroup
                ? '/topic/group/${widget.id}'
                : '/topic/messages/$userId',
            callback: (frame) {
              if (frame.body == null) return;
              final data = jsonDecode(frame.body!);
              if (data is Map) {
                setState(() => _messages.add(Map<String, dynamic>.from(data)));
                _toBottom();
              }
            },
          );
        },
        onWebSocketError: (_) {},
      ),
    )..activate();
  }

  void _toBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final body = {
      'content': text,
      'senderId': _currentUserId,
      'senderName': _currentUserName,
      'status': 'SENT',
      'type': 'TEXT',
      'timestamp': DateTime.now().toIso8601String(),
      if (widget.isGroup) 'groupId': widget.id else 'receiverId': widget.id,
    };
    _stomp?.send(
      destination: widget.isGroup ? '/app/group-chat' : '/app/chat',
      body: jsonEncode(body),
    );
    setState(() => _messages.add(body));
    _controller.clear();
    _toBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171120),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF21182F),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (_, index) {
                final msg = _messages[index];
                final isMe = msg['senderId']?.toString() == _currentUserId;
                return Align(
                  alignment: isMe
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 280),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.pinkAccent : const Color(0xFF302342),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${msg['content'] ?? ''}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Nhập tin nhắn...',
                        hintStyle: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _send,
                    icon: const Icon(Icons.send, color: Colors.pinkAccent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
