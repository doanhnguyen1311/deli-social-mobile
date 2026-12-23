import 'package:deli_social_mobile/pages/message/message.dart';
import 'package:deli_social_mobile/service/friend-api/friend-service.dart';
import 'package:deli_social_mobile/model/Friend/Friend.dart';
import 'package:flutter/material.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  // --- Trạng thái cho Danh sách bạn bè (Friends) ---
  List<Friend> _friends = [];
  bool _isFriendsLoading = true;
  String? _friendsErrorMessage;

  // --- Trạng thái cho Gợi ý kết bạn (Suggestions) ---
  List<Friend> _suggestions = [];
  bool _isSuggestionsLoading = true;
  String? _suggestionsErrorMessage;
  
  // --- Theo dõi các user đã gửi lời mời ---
  Set<String> _sentRequestIds = {};
  
  // --- Theo dõi số bạn chung cho mỗi suggestion ---
  Map<String, int> _mutualFriendsCount = {};

  @override
  void initState() {
    super.initState();
    _loadFriendsData();
    _loadSuggestionsData();
  }

  // --- Hàm gọi API lấy danh sách bạn bè ---
  Future<void> _loadFriendsData() async {
    setState(() {
      _isFriendsLoading = true;
      _friendsErrorMessage = null;
    });

    final apiResponse = await FriendService.getFriends();

    if (!mounted) return;

    setState(() {
      _isFriendsLoading = false;
      if (apiResponse.success) {
        _friends = apiResponse.data ?? [];
      } else {
        _friendsErrorMessage = apiResponse.message;
        if (apiResponse.statusCode == 401) {
          _friendsErrorMessage = "Phiên đăng nhập hết hạn.";
        }
      }
    });
  }

  // --- Hàm gọi API lấy gợi ý ---
  Future<void> _loadSuggestionsData() async {
    setState(() {
      _isSuggestionsLoading = true;
      _suggestionsErrorMessage = null;
    });

    try {
      final apiResponse = await FriendService.getSuggestions();

      if (!mounted) return;

      if (apiResponse.success) {
        setState(() {
          _suggestions = apiResponse.data ?? [];
        });
        
        // Load số bạn chung cho mỗi suggestion
        _loadMutualFriendsCount();
      } else if (mounted) {
        setState(() => _suggestionsErrorMessage = apiResponse.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _suggestionsErrorMessage = 'Không thể tải gợi ý: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSuggestionsLoading = false;
        });
      }
    }
  }

  // --- Hàm load số bạn chung cho tất cả suggestions ---
  Future<void> _loadMutualFriendsCount() async {
    for (var suggestion in _suggestions) {
      if (suggestion.id != null) {
        try {
          final response = await FriendService.getMutualFriendsCount(suggestion.id!);
          if (mounted && response.success) {
            setState(() {
              _mutualFriendsCount[suggestion.id!] = response.data ?? 0;
            });
          }
        } catch (e) {
          print("Lỗi khi load mutual friends cho ${suggestion.name}: $e");
        }
      }
    }
  }

  // --- Hàm gửi lời mời kết bạn ---
  Future<void> _sendFriendRequest(Friend friend) async {
    if (friend.id == null) return;
    
    // Hiển thị loading
    setState(() {
      _sentRequestIds.add(friend.id!);
    });

    try {
      final response = await FriendService.sendFriendRequest(friend.id!);
      
      if (!mounted) return;

      if (response.success) {
        // Thành công - hiển thị thông báo
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Đã gửi lời mời kết bạn tới ${friend.name}"),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
        
        // Giữ trạng thái đã gửi (không xóa khỏi _sentRequestIds)
      } else {
        // Thất bại - xóa khỏi danh sách đã gửi
        setState(() {
          _sentRequestIds.remove(friend.id);
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message ?? "Không thể gửi lời mời kết bạn"),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _sentRequestIds.remove(friend.id);
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Lỗi: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(color: Colors.transparent),
        child: SafeArea(
          child: RefreshIndicator(
            color: Colors.pinkAccent,
            onRefresh: () async {
              await Future.wait([
                _loadFriendsData(),
                _loadSuggestionsData(),
              ]);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    
                    // --- Tiêu đề chính ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Danh sách bạn bè",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "${_friends.length} bạn bè",
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // --- Phần 1: Danh sách bạn bè ---
                    _buildFriendsSection(),

                    const SizedBox(height: 30),
                    Divider(color: Colors.white.withOpacity(0.1), thickness: 1),
                    const SizedBox(height: 20),

                    // --- Phần 2: Tiêu đề Gợi ý ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Những người bạn có thể biết",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_suggestions.isNotEmpty)
                          Text(
                            "${_suggestions.length} gợi ý",
                            style: TextStyle(
                              color: Colors.grey.shade400,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // --- Phần 3: Danh sách gợi ý ---
                    _buildSuggestionsSection(),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Xây dựng phần danh sách bạn bè ---
  Widget _buildFriendsSection() {
    if (_isFriendsLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(color: Colors.pinkAccent),
        ),
      );
    }

    if (_friendsErrorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
              const SizedBox(height: 12),
              Text(
                _friendsErrorMessage!,
                style: const TextStyle(color: Colors.redAccent),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _loadFriendsData,
                icon: const Icon(Icons.refresh),
                label: const Text("Tải lại"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_friends.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.people_outline,
                size: 64,
                color: Colors.grey.shade600,
              ),
              const SizedBox(height: 16),
              Text(
                "Chưa có bạn bè nào",
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Hãy thêm bạn bè từ gợi ý bên dưới",
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: _friends.length,
      itemBuilder: (context, index) {
        return FriendListItem(friend: _friends[index]);
      },
    );
  }

  // --- Xây dựng phần danh sách gợi ý ---
  Widget _buildSuggestionsSection() {
    if (_isSuggestionsLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: CircularProgressIndicator(
            color: Colors.pinkAccent,
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (_suggestionsErrorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.cloud_off, color: Colors.redAccent, size: 40),
              const SizedBox(height: 8),
              Text(_suggestionsErrorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
              const SizedBox(height: 8),
              ElevatedButton.icon(onPressed: _loadSuggestionsData, icon: const Icon(Icons.refresh), label: const Text('Tải lại')),
            ],
          ),
        ),
      );
    }

    if (_suggestions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.person_search,
                size: 64,
                color: Colors.grey.shade600,
              ),
              const SizedBox(height: 16),
              Text(
                "Hiện chưa có gợi ý nào",
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: _suggestions.length,
      itemBuilder: (context, index) {
        final suggestion = _suggestions[index];
        final isSent = _sentRequestIds.contains(suggestion.id);
        final mutualCount = _mutualFriendsCount[suggestion.id];
        
        return SuggestionListItem(
          friend: suggestion,
          mutualFriendsCount: mutualCount,
          isSent: isSent,
          onAddFriend: () => _sendFriendRequest(suggestion),
        );
      },
    );
  }
}

// ==================== WIDGET ITEM BẠN BÈ ====================
class FriendListItem extends StatelessWidget {
  final Friend friend;
  const FriendListItem({super.key, required this.friend});

  String _getInitials(String name) {
    if (name.isEmpty) return "?";
    List<String> parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return "?";
    String initials = parts[0][0];
    if (parts.length > 1) initials += parts.last[0];
    return initials.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    const cardColor = Color(0xFF34294D);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.pinkAccent.withOpacity(0.2),
            child: Text(
              _getInitials(friend.name),
              style: const TextStyle(
                color: Colors.pinkAccent,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  friend.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  friend.address ?? "Chưa có địa chỉ",
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Nhắn tin',
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.pinkAccent),
            onPressed: friend.id.isEmpty ? null : () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ChatThreadPage(
                title: friend.name, id: friend.id, isGroup: false,
              )),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== WIDGET ITEM GỢI Ý ====================
class SuggestionListItem extends StatelessWidget {
  final Friend friend;
  final int? mutualFriendsCount;
  final bool isSent;
  final VoidCallback onAddFriend;

  const SuggestionListItem({
    super.key,
    required this.friend,
    this.mutualFriendsCount,
    required this.isSent,
    required this.onAddFriend,
  });

  String _getInitials(String name) {
    if (name.isEmpty) return "?";
    List<String> parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return "?";
    String initials = parts[0][0];
    if (parts.length > 1) initials += parts.last[0];
    return initials.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    const cardColor = Color(0xFF2A223B);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSent 
              ? Colors.green.withOpacity(0.3)
              : Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.blueAccent.withOpacity(0.2),
            child: Text(
              _getInitials(friend.name),
              style: const TextStyle(
                color: Colors.blueAccent,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Tên và thông tin
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  friend.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Hiển thị số bạn chung
                if (mutualFriendsCount != null && mutualFriendsCount! > 0)
                  Row(
                    children: [
                      Icon(
                        Icons.people,
                        size: 14,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "$mutualFriendsCount bạn chung",
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  )
                else if (mutualFriendsCount == null)
                  // Đang load số bạn chung
                  SizedBox(
                    height: 14,
                    width: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.grey.shade600,
                    ),
                  )
                else
                  Text(
                    "Gợi ý cho bạn",
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Nút thêm bạn bè
          if (isSent)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.check, size: 14, color: Colors.green),
                  SizedBox(width: 4),
                  Text(
                    "Đã gửi",
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: onAddFriend,
              icon: const Icon(Icons.person_add, size: 16),
              label: const Text("Thêm"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 34),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
