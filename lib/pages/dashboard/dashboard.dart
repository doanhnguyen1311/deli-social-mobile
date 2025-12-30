import 'package:deli_social_mobile/service/dashboard/dashboard-service.dart';
import 'package:deli_social_mobile/pages/dashboard/listFriend/listFriend.dart';
import 'package:deli_social_mobile/pages/profile/profile.dart';
import 'package:flutter/material.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  bool isLoading = false;

  // Dữ liệu mẫu cho stories
  final List<Map<String, dynamic>> stories = [
    {'name': 'Your Story', 'avatar': '', 'hasStory': false, 'isYou': true},
    {'name': 'Nguyễn Văn A', 'avatar': '', 'hasStory': true, 'isYou': false},
    {'name': 'Trần Thị B', 'avatar': '', 'hasStory': true, 'isYou': false},
    {'name': 'Lê Văn C', 'avatar': '', 'hasStory': true, 'isYou': false},
    {'name': 'Phạm Thị D', 'avatar': '', 'hasStory': true, 'isYou': false},
  ];

  // Dữ liệu mẫu cho posts
  final List<Map<String, dynamic>> posts = [
    {
      'userName': 'Nguyễn Đắc Tịnh Tín',
      'avatar': '',
      'timeAgo': '15 hours ago',
      'image': '',
      'likes': 273,
      'caption': 'Nguyễn Đắc Tịnh Tín 😊',
      'captionTime': '12 hours ago',
    },
    {
      'userName': 'Nguyễn Đắc Tịnh Tín',
      'avatar': '',
      'timeAgo': '16 hours ago',
      'image': '',
      'likes': 156,
      'caption': 'Nguyễn Đắc Tịnh Tín',
      'captionTime': '12 hours ago',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        padding: EdgeInsets.all(16),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Story Section
                  Container(
                    height: 110,
                    color: Colors.transparent,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: stories.length,
                      itemBuilder: (context, index) {
                        return _buildStoryItem(stories[index]);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Newsfeed Section
                  Expanded(
                    child: ListView.builder(
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        return _buildPostItem(posts[index]);
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildStoryItem(Map<String, dynamic> story) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      width: 70,
      decoration: BoxDecoration(color: Colors.transparent),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: story['hasStory']
                      ? const LinearGradient(
                          colors: [Colors.purple, Colors.orange],
                        )
                      : null,
                  border: story['isYou']
                      ? Border.all(color: Colors.grey, width: 2)
                      : null,
                ),
                padding: const EdgeInsets.all(3),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.grey[800],
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
              if (story['isYou'])
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF2D2D44),
                        width: 2,
                      ),
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            story['name'],
            style: const TextStyle(color: Colors.white, fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPostItem(Map<String, dynamic> post) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Color.fromARGB(100, 56, 42, 75),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color.fromARGB(255, 216, 235, 44).withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.grey[700],
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post['userName'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        post['timeAgo'],
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  onPressed: () {},
                ),
              ],
            ),
          ),
          // Image
          Container(
            width: double.infinity,
            height: 300,
            color: Colors.grey[800],
            child: const Center(
              child: Icon(Icons.image, color: Colors.white54, size: 64),
            ),
          ),
          // Actions
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.favorite_border, color: Colors.white),
                  onPressed: () {},
                ),
                IconButton(
                  icon: const Icon(
                    Icons.mode_comment_outlined,
                    color: Colors.white,
                  ),
                  onPressed: () {},
                ),
                IconButton(
                  icon: const Icon(Icons.send_outlined, color: Colors.white),
                  onPressed: () {},
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.bookmark_border, color: Colors.white),
                  onPressed: () {},
                ),
              ],
            ),
          ),
          // Likes
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${post['likes']} likes',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          // Caption
          if (post['caption'].isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: post['caption'],
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          if (post['captionTime'].isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
              child: Text(
                post['captionTime'],
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
