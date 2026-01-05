import 'dart:io';
import 'dart:ui';
import 'package:deli_social_mobile/service/dashboard/dashboard-service.dart';
import 'package:deli_social_mobile/model/User.dart';
import 'package:deli_social_mobile/pages/layout/change-avatar.dart';
import 'package:flutter/material.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<StatefulWidget> createState() => _ProfileState();
}

class _StatItem extends StatelessWidget {
  final String title;
  final String value;

  const _StatItem({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(title, style: TextStyle(color: Colors.white, fontSize: 13)),
      ],
    );
  }
}

class _ProfileState extends State<Profile> {
  User? user;
  bool isLoading = true;
  String? avatar;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  final Color _glowColor = const Color.fromARGB(
    255,
    117,
    63,
    124,
  ).withValues(alpha: 0.4);
  final Color _borderColor = const Color.fromARGB(
    255,
    216,
    235,
    44,
  ).withValues(alpha: 0.4);

  Future<void> _loadUserInfo() async {
    final result = await DashboardService.getInfo();
    if (!mounted) return;

    if (result.success) {
      user = result.data;
      if ((user?.profile.avatarUrl ?? "").isNotEmpty) {
        final imageResult = await DashboardService.getImageById(
          user!.profile.avatarUrl!,
        );
        if (imageResult.success && imageResult.data.isNotEmpty) {
          avatar = imageResult.data;
        }
      }
      setState(() {
        isLoading = false;
      });
    } else {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  Future<void> _navigateToChangeAvatar() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ChangeAvatarPage()),
    );

    if (result == true && mounted) {
      setState(() {
        isLoading = true;
        avatar = null;
      });
      await _loadUserInfo();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final fullName = user?.profile.fullName ?? "User DeliSocial";
    final bio = user?.profile.bio ?? "Share your story with meaningful content";

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(),
            _buildAvatar(),
            const SizedBox(height: 0),
            Text(
              fullName,
              style: const TextStyle(
                fontSize: 22,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              bio,
              style: TextStyle(color: Colors.white, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            _buildStats(),
            const SizedBox(height: 20),
            _buildActionButton(),
            const SizedBox(height: 30),
            _buildPostGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SizedBox(height: 40);
  }

  Widget _buildAvatar() {
    return Transform.translate(
      offset: const Offset(0, -20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _borderColor, width: 2),
              boxShadow: [
                BoxShadow(
                  color: _glowColor.withValues(alpha: 0.5),
                  blurRadius: 15,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 60,
              backgroundColor: Colors.grey[900],
              backgroundImage: (avatar != null && avatar!.startsWith("http"))
                  ? NetworkImage(avatar!)
                  : const AssetImage("assets/image/avatar-default.png")
                        as ImageProvider,
            ),
          ),

          /// ICON CAMERA
          Positioned(
            bottom: 2,
            right: 4,
            child: GestureDetector(
              onTap: _navigateToChangeAvatar,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.6),
                  border: Border.all(color: _borderColor),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: const [
          _StatItem(title: "Followers", value: "5.9K"),
          _StatItem(title: "Posts", value: "173"),
          _StatItem(title: "Following", value: "120"),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: SizedBox(
        width: double.infinity,
        height: 45,
        child: ElevatedButton(
          onPressed: () => {},
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8224E3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
          ),
          child: const Text(
            "Edit Profile",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPostGrid() {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: 18,
      itemBuilder: (_, index) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset("assets/image/demopost.jpg", fit: BoxFit.cover),
        );
      },
    );
  }
}
