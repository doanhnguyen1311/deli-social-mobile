import 'package:deli_social_mobile/service/story/story_service.dart';
import 'package:flutter/material.dart';

class StoryRail extends StatefulWidget {
  const StoryRail({super.key});

  @override
  State<StoryRail> createState() => _StoryRailState();
}

class _StoryRailState extends State<StoryRail> {
  List<Map<String, dynamic>> _stories = [];
  bool _loading = true;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted)
      setState(() {
        _loading = true;
        _error = null;
      });
    try {
      final stories = await StoryService.getStories();
      if (!mounted) return;
      setState(() {
        _stories = stories;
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

  Future<void> _upload() async {
    if (_uploading) return;
    try {
      final file = await StoryService.pickVideo();
      if (file == null) return;
      if (!mounted) return;
      setState(() => _uploading = true);
      await StoryService.createVideoStory(file);
      await _load();
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Đã đăng story')));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _open(Map<String, dynamic> story) async {
    final id = story['id']?.toString();
    if (id == null || id.isEmpty) return;
    try {
      await StoryService.markViewed(id);
      if (mounted) setState(() => story['viewedByMe'] = true);
    } catch (_) {}
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2B203A),
        title: Text(
          'Story của ${story['userId'] ?? 'người dùng'}',
          style: const TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Video story đã được mở. Trình phát video sẽ dùng media URL của story ở bước media viewer.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const SizedBox(
        height: 96,
        child: Center(child: CircularProgressIndicator()),
      );
    if (_error != null) {
      return SizedBox(
        height: 96,
        child: Center(
          child: TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Tải lại story'),
          ),
        ),
      );
    }
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _stories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _StoryTile(
              label: _uploading ? 'Đang tải' : 'Tin của bạn',
              icon: _uploading ? Icons.hourglass_top : Icons.add,
              onTap: _upload,
            );
          }
          final story = _stories[index - 1];
          final viewed = story['viewedByMe'] == true;
          return _StoryTile(
            label: '${story['userId'] ?? 'Story'}',
            icon: viewed ? Icons.play_circle_outline : Icons.play_circle_fill,
            active: !viewed,
            onTap: () => _open(story),
          );
        },
      ),
    );
  }
}

class _StoryTile extends StatelessWidget {
  const _StoryTile({
    required this.label,
    required this.icon,
    required this.onTap,
    this.active = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 78,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: active
                  ? const LinearGradient(
                      colors: [Colors.pinkAccent, Colors.orange],
                    )
                  : null,
              border: active ? null : Border.all(color: Colors.white24),
            ),
            child: CircleAvatar(
              radius: 28,
              backgroundColor: const Color(0xFF302342),
              child: Icon(icon, color: Colors.white),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    ),
  );
}
