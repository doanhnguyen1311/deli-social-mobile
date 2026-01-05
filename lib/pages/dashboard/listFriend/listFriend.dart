import 'package:deli_social_mobile/model/message/list-chat.dart';
import 'package:flutter/material.dart';

class ListChatMessages extends StatefulWidget {
  const ListChatMessages({Key? key}) : super(key: key);

  @override
  State<ListChatMessages> createState() => _ListChatState();
}

class _ListChatState extends State<ListChatMessages> {
  List<OnlineFriend> onlineFriends = [
    OnlineFriend(
      id: "1",
      name: "verna.dare",
      avatar: "https://i.pravatar.cc/150?img=1",
    ),
    OnlineFriend(
      id: "2",
      name: "nikizefanya",
      avatar: "https://i.pravatar.cc/150?img=2",
    ),
    OnlineFriend(
      id: "3",
      name: "zahiraan",
      avatar: "https://i.pravatar.cc/150?img=3",
    ),
    OnlineFriend(
      id: "4",
      name: "monsub_",
      avatar: "https://i.pravatar.cc/150?img=4",
    ),
    OnlineFriend(
      id: "5",
      name: "fatema",
      avatar: "https://i.pravatar.cc/150?img=5",
    ),
  ];

  List<ListChat> friends = [
    ListChat(
      id: "1",
      name: "Nguyễn Văn Doanh",
      avatar: "https://i.pravatar.cc/150?img=1",
      lastMessage: "Recently online, chat now!",
      time: "9:41 PM",
      unread: 0,
      isOnline: true,
    ),
    ListChat(
      id: "2",
      name: "Ngô Kha",
      avatar: "https://i.pravatar.cc/150?img=2",
      lastMessage: "Perfect! We can start with cardio and t...",
      time: "9:34 PM",
      unread: 0,
      isVerified: true,
    ),
    ListChat(
      id: "3",
      name: "Ngô Văn Kha",
      avatar: "https://i.pravatar.cc/150?img=3",
      lastMessage: "Awesome 🤩, will contact you soon!",
      time: "Yesterday",
      unread: 2,
    ),
    ListChat(
      id: "4",
      name: "Ngô Đức Kha",
      avatar: "https://i.pravatar.cc/150?img=4",
      lastMessage: "Got it! Thank you Brian🙏🏻",
      time: "Monday",
      unread: 2,
    ),
    ListChat(
      id: "5",
      name: "Khôn Thị Là",
      avatar: "https://i.pravatar.cc/150?img=5",
      lastMessage: "Mention you in story",
      time: "Sunday",
      unread: 3,
    ),
  ];

  int _currentIndex = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: 20),
            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0f1e24),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search,
                      color: const Color.fromARGB(255, 255, 255, 255),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Search',
                      style: TextStyle(
                        color: const Color.fromARGB(255, 255, 255, 255),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Online Friends Section
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Online friends',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 90,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: onlineFriends.length,
                    itemBuilder: (context, index) {
                      return OnlineFriendItem(friend: onlineFriends[index]);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Messages Section Header
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Messages',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Messages List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: friends.length,
                itemBuilder: (context, index) {
                  return FriendItemCard(listChat: friends[index]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OnlineFriend {
  final String id;
  final String name;
  final String avatar;

  OnlineFriend({required this.id, required this.name, required this.avatar});
}

class OnlineFriendItem extends StatelessWidget {
  final OnlineFriend friend;

  const OnlineFriendItem({Key? key, required this.friend}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Column(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundImage: NetworkImage(friend.avatar),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 56,
            child: Text(
              friend.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class FriendItemCard extends StatelessWidget {
  final ListChat listChat;

  const FriendItemCard({Key? key, required this.listChat}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            /// Avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundImage: NetworkImage(listChat.avatar),
                ),
                if (listChat.isOnline == true)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(width: 12),

            /// Name + message
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        listChat.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      if (listChat.isVerified == true) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified,
                          size: 14,
                          color: Colors.blue,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    listChat.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: const Color.fromARGB(255, 188, 188, 188),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            /// Time + unread badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  listChat.time,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
                if (listChat.unread > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      listChat.unread.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
