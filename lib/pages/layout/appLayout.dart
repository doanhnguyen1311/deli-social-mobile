import 'package:deli_social_mobile/service/message/message-service.dart';
import 'package:deli_social_mobile/pages/dashboard/dashboard.dart';
import 'package:deli_social_mobile/pages/friend/friend.dart';
import 'package:deli_social_mobile/pages/message/message.dart';
import 'package:deli_social_mobile/pages/profile/profile.dart';
import 'package:deli_social_mobile/pages/setting/setting.dart';
import 'package:deli_social_mobile/service/auth/auth-service.dart';
import 'package:deli_social_mobile/service/notifications/push_notification_service.dart';
import 'package:deli_social_mobile/pages/social/game_page.dart';
import 'package:deli_social_mobile/pages/social/groups_page.dart';
import 'package:deli_social_mobile/pages/social/notifications_page.dart';
import 'package:deli_social_mobile/pages/social/people_page.dart';
import 'package:deli_social_mobile/pages/social/tools_page.dart';
import 'package:deli_social_mobile/pages/social/watch_page.dart';
import 'package:flutter/material.dart';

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

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();

    PushNotificationService.instance.initialize(onTap: _handlePushRoute);
  }

  void _handlePushRoute(String route) {
    if (!mounted) return;
    final uri = Uri.tryParse(route);
    if (uri == null) return;
    if (uri.pathSegments.length >= 3 && uri.pathSegments[0] == 'messages') {
      final isGroup = uri.pathSegments[1] == 'group';
      final id = uri.pathSegments[2];
      if (id.isEmpty || (!isGroup && uri.pathSegments[1] != 'private')) return;
      setState(() => _selectedIndex = 3);
      final title =
          uri.queryParameters['title'] ?? (isGroup ? 'Nhóm' : 'Tin nhắn');
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              ChatThreadPage(title: title, id: id, isGroup: isGroup),
        ),
      );
      return;
    }
    if (uri.path == '/messages') {
      setState(() => _selectedIndex = 3);
      return;
    }
  }

  Future<void> _logout() async {
    ChatService.disconnect();
    await PushNotificationService.instance.unregister();
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Bạn muốn đăng xuất khỏi DeliSocial?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _logout();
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
            Image.asset('assets/image/logo-deli.png', width: 45, height: 45),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _titles[_selectedIndex],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Text(
                    "Mobile social workspace",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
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
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            onPressed: _confirmLogout,
            tooltip: 'Đăng xuất',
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
