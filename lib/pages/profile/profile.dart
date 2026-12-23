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

class _ProfileState extends State<Profile> {
  User? user;
  bool isLoading = true;
  String? avatar;
  String? _error;

  final Color _glowColor = const Color.fromARGB(255, 117, 63, 124)
      .withValues(alpha: 0.4);
  final Color _borderColor = const Color.fromARGB(255, 216, 235, 44)
      .withValues(alpha: 0.4);
  final Color _textColorLt = Colors.white.withValues(alpha: 0.9);
  final Color _iconColor = Colors.white.withValues(alpha: 0.7);

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        _error = null;
      });
    }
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
      setState(() {
        isLoading = false;
        _error = result.message.isEmpty ? 'Không thể tải hồ sơ' : result.message;
      });
    }
  }

  Future<void> _navigateToChangeAvatar() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ChangeAvatarPage(),
      ),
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
    const double avatarRadius = 60;
    const double topMargin = avatarRadius + 20;

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null || user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_off_outlined, color: Colors.white70, size: 48),
              const SizedBox(height: 12),
              Text(_error ?? 'Chưa có dữ liệu hồ sơ', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: _loadUserInfo, icon: const Icon(Icons.refresh), label: const Text('Tải lại')),
            ],
          ),
        ),
      );
    }

    final String fullName = user?.profile.fullName ?? 'User DeliSocial';
    final String bio = user?.profile.bio ??
        "Share your story with meaningful content";
    final String location =
        "${user?.province.name ?? "City"}, Vietnam";
    final String websitePlaceholder =
        user?.profile.website ?? "https://com.delisocial.id.vn";

    return Center(
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    width: double.infinity,
                    margin: EdgeInsets.only(top: avatarRadius),
                    padding: EdgeInsets.fromLTRB(
                      25,
                      topMargin + 10,
                      25,
                      30,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: _borderColor, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: _glowColor.withValues(alpha: 0.2),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          fullName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildDetailRow(
                          Icons.menu_book_rounded,
                          "Bio",
                          bio,
                        ),
                        _buildDetailRow(
                          Icons.location_on,
                          "Location",
                          location,
                        ),
                        _buildDetailRow(
                          Icons.link_rounded,
                          "Website",
                          websitePlaceholder,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Stack(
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
                        radius: avatarRadius,
                        backgroundColor: Colors.grey[900],
                        backgroundImage:
                            (avatar != null && avatar!.startsWith("http"))
                                ? NetworkImage(avatar!)
                                : const AssetImage(
                                    "assets/image/avatar-default.png",
                                  ) as ImageProvider,
                      ),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 4,
                      child: GestureDetector(
                        onTap: _navigateToChangeAvatar,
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _iconColor, size: 22),
          const SizedBox(width: 15),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  color: _textColorLt,
                  fontSize: 15,
                  height: 1.4,
                ),
                children: [
                  TextSpan(
                    text: "$label: ",
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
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
