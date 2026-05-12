import 'dart:convert';

import 'package:deli_social_mobile/pages/dashboard/dashboard.dart';
import 'package:deli_social_mobile/pages/friend/friend.dart';
import 'package:deli_social_mobile/pages/message/message.dart';
import 'package:deli_social_mobile/pages/profile/profile.dart';
import 'package:deli_social_mobile/pages/setting/setting.dart';
import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/auth/auth-service.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:deli_social_mobile/pages/social/game_page.dart';
import 'package:deli_social_mobile/pages/social/groups_page.dart';
import 'package:deli_social_mobile/pages/social/notifications_page.dart';
import 'package:deli_social_mobile/pages/social/people_page.dart';
import 'package:deli_social_mobile/pages/social/tools_page.dart';
import 'package:deli_social_mobile/pages/social/watch_page.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';

class AppLayout extends StatefulWidget {
  final Widget child;
  const AppLayout({Key? key, required this.child}) : super(key: key);

  @override
  State<AppLayout> createState() => _AppLayoutState();
}

class _AppLayoutState extends State<AppLayout> {
  final List<Widget> _pages = [
    const Dashboard(),
    const PeoplePage(),
    const FriendsScreen(),
    const MessagesPage(),
    const GroupsPage(),
    const WatchPage(),
    const GamePage(),
    const NotificationsPage(),
    const Profile(),
    Settings(),
    const ToolsPage(),
  ];
  final List<String> _titles = const [
    'DeliSocial',
    'Mọi người',
    'Bạn bè',
    'Tin nhắn',
    'Nhóm',
    'Watch',
    'Game',
    'Thông báo',
    'Hồ sơ',
    'Cài đặt',
    'Công cụ',
  ];
  final List<int> _bottomPageIndexes = const [0, 2, 3, 4, 8];

  int _selectedIndex = 0;
  StompClient? _notificationClient;
  String? _currentUserId;

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    _connectMessageNotifications();
  }

  @override
  void dispose() {
    _notificationClient?.deactivate();
    super.dispose();
  }

  Future<void> _connectMessageNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    _currentUserId = prefs.getString('userId');
    if (token == null || _currentUserId == null || _currentUserId!.isEmpty) {
      return;
    }

    final wsUrl = SocialApi.uri('/ws')
        .toString()
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');

    _notificationClient = StompClient(
      config: StompConfig(
        url: wsUrl,
        stompConnectHeaders: {'Authorization': 'Bearer $token'},
        webSocketConnectHeaders: {'Authorization': 'Bearer $token'},
        onConnect: (StompFrame frame) async {
          _notificationClient?.subscribe(
            destination: '/topic/messages/$_currentUserId',
            callback: _handleIncomingNotification,
          );

          try {
            final groups = SocialApi.list(
              await SocialApi.get('/api/messages/group-conversations'),
            );
            for (final group in groups) {
              final groupId = group['groupId'] ?? group['id'];
              if (groupId == null) continue;
              _notificationClient?.subscribe(
                destination: '/topic/group/$groupId',
                callback: _handleIncomingNotification,
              );
            }
          } catch (_) {}
        },
        onWebSocketError: (_) {},
      ),
    )..activate();
  }

  void _handleIncomingNotification(StompFrame frame) {
    if (!mounted || frame.body == null) return;
    final decoded = jsonDecode(frame.body!);
    if (decoded is! Map) return;
    final message = Map<String, dynamic>.from(decoded);
    if (message['senderId']?.toString() == _currentUserId) return;

    final sender = conversationTitle(message, _currentUserId);
    final content = '${message['content'] ?? ''}'.trim();
    final text = content.isEmpty ? 'Bạn có tin nhắn mới' : content;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF302342),
        content: Text('$sender: $text'),
        action: SnackBarAction(
          label: 'Mở',
          textColor: Colors.pinkAccent,
          onPressed: () => _onNavItemTapped(3),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    _notificationClient?.deactivate();
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Cho phép ảnh nền tràn lên dưới AppBar
      extendBodyBehindAppBar: true,
      extendBody: true,
      drawer: _buildDrawer(),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color.fromARGB(255, 230, 80, 185),
                    Color.fromARGB(255, 212, 180, 241),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              // child: const Center(
              //   child: Text(
              //     "DS",
              //     style: TextStyle(
              //       color: Colors.white,
              //       fontWeight: FontWeight.bold,
              //       fontSize: 18,
              //     ),
              //   ),
              // ),
              child: Image.asset('assets/image/logo-deli.png'),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _titles[_selectedIndex],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  "Mobile social workspace",
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_rounded,
                  color: Colors.white,
                ),
                onPressed: () => _onNavItemTapped(7),
                tooltip: 'Thông báo',
              ),
              if (_selectedIndex != 7)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC143C),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),

      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/image/background.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: IndexedStack(index: _selectedIndex, children: _pages),
        ),
      ),

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.transparent,
          boxShadow: [
            BoxShadow(
              color: Colors.transparent,
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _bottomPageIndexes.contains(_selectedIndex)
              ? _bottomPageIndexes.indexOf(_selectedIndex)
              : 0,
          onTap: (index) => _onNavItemTapped(_bottomPageIndexes[index]),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: const Color.fromARGB(255, 221, 111, 99),
          unselectedItemColor: const Color(0xFF999999),
          selectedIconTheme: const IconThemeData(
            color: Color.fromARGB(255, 176, 92, 109),
            size: 28,
          ),
          unselectedIconTheme: const IconThemeData(
            color: Color(0xFF999999),
            size: 24,
          ),
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
          items: [
            BottomNavigationBarItem(
              icon: Icon(
                _selectedIndex == 0 ? Icons.home : Icons.home_outlined,
              ),
              label: 'Trang chủ',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                _selectedIndex == 2 ? Icons.people : Icons.people_outlined,
              ),
              label: 'Bạn bè',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                _selectedIndex == 3 ? Icons.chat : Icons.chat_outlined,
              ),
              label: 'Tin nhắn',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                _selectedIndex == 4 ? Icons.groups : Icons.groups_outlined,
              ),
              label: 'Nhóm',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                _selectedIndex == 8 ? Icons.person : Icons.person_outlined,
              ),
              label: 'Hồ sơ',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    final entries = [
      (0, Icons.home_outlined, 'Trang chủ'),
      (1, Icons.person_search, 'Mọi người'),
      (2, Icons.people_outline, 'Bạn bè'),
      (3, Icons.forum_outlined, 'Tin nhắn'),
      (4, Icons.groups_outlined, 'Nhóm'),
      (5, Icons.ondemand_video_outlined, 'Watch'),
      (6, Icons.style_outlined, 'Game / Deck'),
      (7, Icons.notifications_none, 'Thông báo'),
      (8, Icons.person_outline, 'Hồ sơ'),
      (9, Icons.settings_outlined, 'Cài đặt'),
      (10, Icons.tune, 'AI / Admin'),
    ];
    return Drawer(
      backgroundColor: const Color(0xFF1B1427),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'DeliSocial',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            ...entries.map(
              (entry) => ListTile(
                selected: _selectedIndex == entry.$1,
                selectedTileColor: Colors.pinkAccent.withValues(alpha: 0.16),
                leading: Icon(entry.$2, color: Colors.white70),
                title: Text(
                  entry.$3,
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _onNavItemTapped(entry.$1);
                },
              ),
            ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text(
                'Đăng xuất',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}
