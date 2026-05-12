import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class PeoplePage extends StatefulWidget {
  const PeoplePage({super.key});

  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  final TextEditingController _query = TextEditingController();
  List<Map<String, dynamic>> _suggestions = [];
  List<Map<String, dynamic>> _results = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final decoded = await SocialApi.get('/relationship/suggestions');
      if (mounted) {
        setState(() {
          _suggestions = SocialApi.list(decoded);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _search() async {
    final text = _query.text.trim();
    if (text.isEmpty) {
      setState(() => _results = []);
      return;
    }
    final decoded = await SocialApi.get('/accounts/search-users', {'q': text, 'keyword': text});
    setState(() => _results = SocialApi.list(decoded));
  }

  Future<void> _request(String? id) async {
    if (id == null || id.isEmpty) return;
    await SocialApi.post('/relationship/request', params: {'toUserId': id});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã gửi lời mời kết bạn')));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _results.isNotEmpty ? _results : _suggestions;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  const SectionTitle(title: 'Mọi người', icon: Icons.person_search),
                  SocialPanel(
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _query,
                            onSubmitted: (_) => _search(),
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Tìm theo tên, username, email...',
                              hintStyle: TextStyle(color: Colors.white54),
                            ),
                          ),
                        ),
                        IconButton(onPressed: _search, icon: const Icon(Icons.search, color: Colors.pinkAccent)),
                      ],
                    ),
                  ),
                  SectionTitle(title: _results.isNotEmpty ? 'Kết quả tìm kiếm' : 'Gợi ý kết bạn', icon: Icons.people_alt_outlined, trailing: '${items.length}'),
                  if (items.isEmpty)
                    const EmptyState(message: 'Không tìm thấy người dùng', icon: Icons.person_off_outlined)
                  else
                    ...items.map((item) => SocialPanel(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(backgroundColor: Colors.blueAccent, child: Text(initials(displayName(item)))),
                            title: Text(displayName(item), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                            subtitle: Text('${item['username'] ?? item['email'] ?? item['address'] ?? item['province'] ?? ''}', style: const TextStyle(color: Colors.white60)),
                            trailing: FilledButton.tonal(
                              onPressed: () => _request((item['id'] ?? item['userId'])?.toString()),
                              child: const Text('Thêm'),
                            ),
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}
