import 'package:deli_social_mobile/api/appRoute.dart';
import 'package:deli_social_mobile/pages/dashboard/dashboard.dart';
import 'package:deli_social_mobile/pages/dashboard/listFriend/listFriend.dart';
import 'package:deli_social_mobile/pages/friend/friend.dart';
import 'package:deli_social_mobile/pages/profile/profile.dart';
import 'package:deli_social_mobile/pages/setting/setting.dart';
import 'package:flutter/material.dart';
import 'dart:ui';

class AppLayout extends StatefulWidget {
  final Widget child;
  const AppLayout({Key? key, required this.child}) : super(key: key);

  @override
  State<AppLayout> createState() => _AppLayoutState();
}

class _AppLayoutState extends State<AppLayout> {
  int _selectedIndex = 0;

  final Color primaryColor = const Color(0xFF8224E3);

  final List<Widget> _pages = [
    Dashboard(),
    FriendsScreen(),
    ListChatMessages(),
    Profile(),
    Settings(),
  ];

  final List<String> _titles = [
    'DeliSocial',
    'Bạn bè',
    'Tin nhắn',
    'Hồ sơ',
    'Cài đặt',
  ];

  void _onNavItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        /// ===== BACKGROUND IMAGE =====
        Positioned.fill(
          child: Image.asset('assets/image/background.jpg', fit: BoxFit.cover),
        ),

        /// ===== MAIN LAYOUT =====
        Scaffold(
          extendBody: true,
          backgroundColor: Colors.transparent,

          /// ================= HEADER =================
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            centerTitle: true,
            title: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                _titles[_selectedIndex],
                style: TextStyle(
                  color: primaryColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            leading: _selectedIndex != 0
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: primaryColor,
                    onPressed: () {
                      setState(() => _selectedIndex = 0);
                    },
                  )
                : null,
            actions: [
              _buildCircleIcon(Icons.notifications_rounded),
              const SizedBox(width: 12),
              _buildCircleIcon(Icons.settings_rounded),
              const SizedBox(width: 12),
            ],
          ),

          /// ================= BODY =================
          body: SafeArea(
            child: Stack(
              children: [IndexedStack(index: _selectedIndex, children: _pages)],
            ),
          ),

          /// ================= BOTTOM NAV =================
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _selectedIndex,
            backgroundColor: Colors.transparent,
            onTap: _onNavItemTapped,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: primaryColor,
            unselectedItemColor: Colors.grey,
            selectedFontSize: 12,
            unselectedFontSize: 12,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded),
                label: 'Trang chủ',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.people_rounded),
                label: 'Bạn bè',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_rounded),
                label: 'Chat',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded),
                label: 'Hồ sơ',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings_rounded),
                label: 'Cài đặt',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCircleIcon(IconData icon) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon),
        color: primaryColor,
        onPressed: () {},
      ),
    );
  }
}
