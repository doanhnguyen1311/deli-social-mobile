import 'dart:ui';
import 'package:deli_social_mobile/api/dashboard/dashboard-api.dart';
import 'package:deli_social_mobile/model/User.dart';
import 'package:flutter/material.dart';

class Profile extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  User? user;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final result = await DashboardService.getInfo();

    if (!mounted) return;

    if (result.success) {
      setState(() {
        user = result.data;
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    const double avatarRadius = 55;

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: avatarRadius),
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    avatarRadius + 20,
                    20,
                    30,
                  ),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(35, 196, 169, 169),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: (0.3)),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: (0.3)),
                        blurRadius: 20,
                        spreadRadius: 2,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        user?.profile.fullName ?? 'DeliSocial User',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user?.profile.bio ?? "Người hướng nội",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: (0.8)),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 30),
                      _buildThemeToggle(),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFDC143C), Color(0xFFFFD700)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: CircleAvatar(
                  radius: avatarRadius,
                  backgroundColor: Colors.grey[900],
                  backgroundImage: const AssetImage('assets/images/avatar.png'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeToggle() {
    return Container(
      width: 200,
      height: 45,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: (0.3)),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFDC143C),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Text("Sáng", style: TextStyle(color: Colors.white)),
            ),
          ),
          Expanded(
            child: Container(
              alignment: Alignment.center,
              child: const Text("Tối", style: TextStyle(color: Colors.white54)),
            ),
          ),
        ],
      ),
    );
  }
}
