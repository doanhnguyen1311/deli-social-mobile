import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class PostDetailPage extends StatefulWidget {
  final String postId;

  const PostDetailPage({super.key, required this.postId});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  Map<String, dynamic>? _post;
  List<Map<String, dynamic>> _comments = [];
  String? _error;
  bool _loading = true;
  bool _sending = false;
  final _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        SocialApi.get('/post/${widget.postId}'),
        SocialApi.get('/comments/${widget.postId}/post'),
      ]);
      if (!mounted) return;
      setState(() {
        _post = SocialApi.map(results[0]);
        _comments = SocialApi.list(results[1]);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _toggleLike() async {
    final post = _post;
    if (post == null) return;
    final liked = post['likedByMe'] == true;
    setState(() {
      post['likedByMe'] = !liked;
      post['likeCount'] = (post['likeCount'] ?? 0) + (liked ? -1 : 1);
    });
    try {
      await SocialApi.post(
        '/post/${widget.postId}/like',
        body: {'reaction': 'LIKE'},
      );
    } catch (_) {
      _load();
    }
  }

  Future<void> _sendComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await SocialApi.post(
        '/comments',
        body: {
          'postId': int.tryParse(widget.postId) ?? widget.postId,
          'content': content,
        },
      );
      _commentController.clear();
      final comments = SocialApi.list(
        await SocialApi.get('/comments/${widget.postId}/post'),
      );
      if (mounted) setState(() => _comments = comments);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _share() async {
    try {
      await SocialApi.post(
        '/post/${widget.postId}/share',
        body: {'content': '', 'visibility': 'PUBLIC'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã chia sẻ bài viết')));
      _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Bài viết'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ErrorState(message: _error!, onRetry: _load)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _PostCard(post: _post!, onLike: _toggleLike, onShare: _share),
                  const SizedBox(height: 16),
                  SectionTitle(
                    title: 'Bình luận',
                    icon: Icons.mode_comment_outlined,
                    trailing: '${_comments.length}',
                  ),
                  if (_comments.isEmpty)
                    const EmptyState(
                      message: 'Chưa có bình luận',
                      icon: Icons.chat_bubble_outline,
                    )
                  else
                    ..._comments.map(
                      (comment) => _CommentTile(comment: comment),
                    ),
                  const SizedBox(height: 12),
                  _CommentComposer(
                    controller: _commentController,
                    sending: _sending,
                    onSend: _sendComment,
                  ),
                ],
              ),
            ),
    );
  }
}

class _PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final VoidCallback onLike;
  final VoidCallback onShare;

  const _PostCard({
    required this.post,
    required this.onLike,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final author = displayName(post);
    final liked = post['likedByMe'] == true;
    return SocialPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(child: Text(initials(author))),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  author,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                timeLabel(post['updatedAt']?.toString()),
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${post['content'] ?? ''}',
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${post['likeCount'] ?? 0} lượt thích',
                style: const TextStyle(color: Colors.white54),
              ),
              const Spacer(),
              Text(
                '${post['commentCount'] ?? 0} bình luận',
                style: const TextStyle(color: Colors.white54),
              ),
            ],
          ),
          const Divider(color: Colors.white12),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onLike,
                  icon: Icon(
                    liked ? Icons.favorite : Icons.favorite_border,
                    color: liked ? Colors.pinkAccent : Colors.white70,
                  ),
                  label: const Text('Thích'),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(
                    Icons.mode_comment_outlined,
                    color: Colors.white70,
                  ),
                  label: const Text('Bình luận'),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: onShare,
                  icon: const Icon(Icons.share_outlined, color: Colors.white70),
                  label: const Text('Chia sẻ'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final Map<String, dynamic> comment;
  const _CommentTile({required this.comment});

  @override
  Widget build(BuildContext context) {
    final author = displayName(comment);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Text(initials(author))),
      title: Text(
        author,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        '${comment['content'] ?? ''}',
        style: const TextStyle(color: Colors.white70),
      ),
    );
  }
}

class _CommentComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  const _CommentComposer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            minLines: 1,
            maxLines: 3,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Viết bình luận...',
              hintStyle: TextStyle(color: Colors.white54),
            ),
          ),
        ),
        IconButton(
          onPressed: sending ? null : onSend,
          icon: sending
              ? const CircularProgressIndicator()
              : const Icon(Icons.send, color: Colors.pinkAccent),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, color: Colors.white70, size: 48),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Tải lại'),
          ),
        ],
      ),
    ),
  );
}
