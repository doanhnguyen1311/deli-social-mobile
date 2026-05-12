import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class WatchPage extends StatefulWidget {
  const WatchPage({super.key});

  @override
  State<WatchPage> createState() => _WatchPageState();
}

class _WatchPageState extends State<WatchPage> {
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final feeds = SocialApi.list(await SocialApi.get('/post/feeds'));
      setState(() {
        _posts = feeds.where((post) {
          final medias = post['mediaList'];
          return medias is List && medias.isNotEmpty;
        }).toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  SectionTitle(title: 'Watch', icon: Icons.ondemand_video_outlined, trailing: '${_posts.length} media'),
                  if (_posts.isEmpty)
                    const EmptyState(message: 'Chưa có nội dung media', icon: Icons.video_library_outlined)
                  else
                    ..._posts.map(_card),
                ],
              ),
            ),
    );
  }

  Widget _card(Map<String, dynamic> post) {
    final medias = post['mediaList'] is List ? post['mediaList'] as List : const [];
    final first = medias.isNotEmpty && medias.first is Map ? Map<String, dynamic>.from(medias.first) : <String, dynamic>{};
    final type = '${first['type'] ?? ''}'.toUpperCase();
    return SocialPanel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<String?>(
            future: SocialApi.mediaUrl((first['mediaId'] ?? first['url'])?.toString()),
            builder: (context, snapshot) {
              final url = snapshot.data;
              return Container(
                height: 260,
                width: double.infinity,
                decoration: const BoxDecoration(color: Colors.black38),
                child: url == null
                    ? Icon(type == 'VIDEO' ? Icons.play_circle_outline : Icons.image_outlined, color: Colors.white54, size: 64)
                    : Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white54)),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(displayName(post['userProfile'] is Map ? Map<String, dynamic>.from(post['userProfile']) : post), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('${post['content'] ?? ''}', style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
