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
  bool _searching = false;
  String? _error;
  final Set<String> _requestedIds = <String>{};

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
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final decoded = await SocialApi.get('/relationship/suggestions');
      if (mounted) {
        setState(() {
          _suggestions = SocialApi.list(decoded);
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _search() async {
    final text = _query.text.trim();
    if (text.isEmpty) {
      if (mounted) setState(() => _results = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final decoded = await SocialApi.get('/accounts/search-users', {'q': text, 'keyword': text});
      if (mounted) setState(() => _results = SocialApi.list(decoded));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể tìm kiếm: $error')),
      );
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _request(String? id) async {
    if (id == null || id.isEmpty || _requestedIds.contains(id)) return;
    setState(() => _requestedIds.add(id));
    try {
      await SocialApi.post('/relationship/request', params: {'toUserId': id});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã gửi lời mời kết bạn')));
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _requestedIds.remove(id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể gửi lời mời: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _results.isNotEmpty ? _results : _suggestions;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off, color: Colors.white70, size: 44),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 12),
                        FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Tải lại')),
                      ],
                    ),
                  ),
                )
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
                        IconButton(
                          onPressed: _searching ? null : _search,
                          icon: _searching
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.search, color: Colors.pinkAccent),
                        ),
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
                              onPressed: _requestedIds.contains((item['id'] ?? item['userId'])?.toString())
                                  ? null
                                  : () => _request((item['id'] ?? item['userId'])?.toString()),
                              child: Text(_requestedIds.contains((item['id'] ?? item['userId'])?.toString()) ? 'Đã gửi' : 'Thêm'),
                            ),
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}
