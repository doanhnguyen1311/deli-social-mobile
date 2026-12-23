import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final TextEditingController _postController = TextEditingController();
  List<Map<String, dynamic>> _feeds = [];
  List<Map<String, dynamic>> _stories = [];
  bool _loading = true;
  bool _posting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _postController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        SocialApi.get('/post/feeds'),
        SocialApi.get('/stories'),
      ]);
      if (!mounted) return;
      setState(() {
        _feeds = SocialApi.list(results[0]);
        _stories = SocialApi.list(results[1]);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _createPost() async {
    final content = _postController.text.trim();
    if (content.isEmpty || _posting) return;
    setState(() => _posting = true);
    try {
      await SocialApi.post('/post', body: {
        'content': content,
        'visibility': 'PUBLIC',
        'mediaList': [],
      });
      _postController.clear();
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _toggleLike(Map<String, dynamic> post) async {
    final id = post['id'];
    if (id == null) return;
    setState(() {
      post['likedByMe'] = post['likedByMe'] != true;
      post['likeCount'] = (post['likeCount'] ?? 0) + (post['likedByMe'] == true ? 1 : -1);
    });
    try {
      await SocialApi.post('/post/$id/like', body: {'reaction': 'LIKE'});
    } catch (_) {
      await _load();
    }
  }

  Future<void> _share(Map<String, dynamic> post) async {
    final id = post['id'];
    if (id == null) return;
    try {
      await SocialApi.post('/post/$id/share', body: {'content': '', 'visibility': 'PUBLIC'});
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _openComments(Map<String, dynamic> post) async {
    final id = post['id'];
    if (id == null) return;
    final controller = TextEditingController();
    List<Map<String, dynamic>> comments = [];
    try {
      comments = SocialApi.list(await SocialApi.get('/comments/$id/post'));
    } catch (_) {}
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1B1427),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          Future<void> send() async {
            final text = controller.text.trim();
            if (text.isEmpty) return;
            await SocialApi.post('/comments', body: {'postId': id, 'content': text});
            controller.clear();
            final reloaded = SocialApi.list(await SocialApi.get('/comments/$id/post'));
            setSheetState(() => comments = reloaded);
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.7,
              child: Column(
                children: [
                  const SectionTitle(title: 'Bình luận', icon: Icons.mode_comment_outlined),
                  Expanded(
                    child: comments.isEmpty
                        ? const EmptyState(message: 'Chưa có bình luận', icon: Icons.chat_bubble_outline)
                        : ListView.builder(
                            itemCount: comments.length,
                            itemBuilder: (context, index) {
                              final comment = comments[index];
                              return ListTile(
                                leading: CircleAvatar(child: Text(initials(displayName(comment)))),
                                title: Text(
                                  displayName(comment),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                  '${comment['content'] ?? ''}',
                                  style: TextStyle(color: Colors.grey.shade300),
                                ),
                              );
                            },
                          ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Viết bình luận...',
                            hintStyle: TextStyle(color: Colors.white54),
                          ),
                        ),
                      ),
                      IconButton(onPressed: send, icon: const Icon(Icons.send, color: Colors.pinkAccent)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    controller.dispose();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        color: Colors.pinkAccent,
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
            : _error != null
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            const Icon(Icons.cloud_off, color: Colors.white70, size: 48),
                            const SizedBox(height: 12),
                            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                            const SizedBox(height: 12),
                            FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Tải lại')),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    children: [
                      _buildComposer(),
                      _buildStories(),
                      const SectionTitle(title: 'Bảng tin', icon: Icons.dynamic_feed_outlined),
                      if (_feeds.isEmpty)
                        const EmptyState(message: 'Chưa có bài viết nào', icon: Icons.article_outlined)
                      else
                        ..._feeds.map(_buildPostCard),
                    ],
                  ),
      ),
    );
  }

  Widget _buildComposer() {
    return SocialPanel(
      child: Row(
        children: [
          const CircleAvatar(backgroundColor: Colors.pinkAccent, child: Icon(Icons.person, color: Colors.white)),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _postController,
              minLines: 1,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Bạn đang nghĩ gì?',
                hintStyle: TextStyle(color: Colors.white54),
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            onPressed: _posting ? null : _createPost,
            icon: _posting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_rounded, color: Colors.pinkAccent),
          ),
        ],
      ),
    );
  }

  Widget _buildStories() {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _stories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _storyBubble('Tin của bạn', Icons.add, false);
          }
          final story = _stories[index - 1];
          return GestureDetector(
            onTap: () async {
              final id = story['id']?.toString();
              if (id != null) await SocialApi.post('/stories/$id/view');
            },
            child: _storyBubble(
              story['userId']?.toString() ?? 'Story',
              story['viewedByMe'] == true ? Icons.play_circle_outline : Icons.play_circle_fill,
              story['viewedByMe'] != true,
            ),
          );
        },
      ),
    );
  }

  Widget _storyBubble(String name, IconData icon, bool active) {
    return SizedBox(
      width: 76,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: active ? const LinearGradient(colors: [Colors.pinkAccent, Colors.orange]) : null,
              border: active ? null : Border.all(color: Colors.white24),
            ),
            child: CircleAvatar(
              radius: 28,
              backgroundColor: const Color(0xFF302342),
              child: Icon(icon, color: Colors.white),
            ),
          ),
          const SizedBox(height: 6),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post) {
    final author = post['userProfile'] is Map ? Map<String, dynamic>.from(post['userProfile']) : post;
    final medias = post['mediaList'] is List ? post['mediaList'] as List : const [];
    return SocialPanel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: CircleAvatar(backgroundColor: Colors.pinkAccent, child: Text(initials(displayName(author)))),
            title: Text(displayName(author), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            subtitle: Text(timeLabel(post['createdAt']?.toString()), style: const TextStyle(color: Colors.white54)),
            trailing: PopupMenuButton<String>(
              color: const Color(0xFF2B203A),
              icon: const Icon(Icons.more_horiz, color: Colors.white),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                PopupMenuItem(value: 'delete', child: Text('Xóa')),
              ],
              onSelected: (value) async {
                final id = post['id'];
                if (id == null) return;
                if (value == 'delete') {
                  await SocialApi.delete('/post/$id');
                  _load();
                }
              },
            ),
          ),
          if ('${post['content'] ?? ''}'.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text('${post['content']}', style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.35)),
            ),
          if (medias.isNotEmpty)
            FutureBuilder<String?>(
              future: SocialApi.mediaUrl((medias.first is Map ? medias.first['mediaId'] ?? medias.first['url'] : medias.first)?.toString()),
              builder: (context, snapshot) {
                final url = snapshot.data;
                return Container(
                  height: 260,
                  width: double.infinity,
                  color: Colors.black26,
                  child: url == null
                      ? const Center(child: Icon(Icons.image, color: Colors.white54, size: 52))
                      : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white54)),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _toggleLike(post),
                  icon: Icon(post['likedByMe'] == true ? Icons.favorite : Icons.favorite_border, color: Colors.pinkAccent),
                ),
                Text('${post['likeCount'] ?? 0}', style: const TextStyle(color: Colors.white70)),
                IconButton(
                  onPressed: () => _openComments(post),
                  icon: const Icon(Icons.mode_comment_outlined, color: Colors.white70),
                ),
                Text('${post['commentCount'] ?? 0}', style: const TextStyle(color: Colors.white70)),
                IconButton(
                  onPressed: () => _share(post),
                  icon: const Icon(Icons.repeat_rounded, color: Colors.white70),
                ),
                Text('${post['shareCount'] ?? 0}', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
