import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final decoded = await SocialApi.get('/notifications');
      if (mounted) {
        setState(() {
          _items = SocialApi.list(decoded);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _readAll() async {
    await SocialApi.put('/notifications/read-all');
    _load();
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
                  SectionTitle(title: 'Thông báo', icon: Icons.notifications_active_outlined, trailing: '${_items.length}'),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _readAll,
                      icon: const Icon(Icons.done_all),
                      label: const Text('Đánh dấu đã đọc'),
                    ),
                  ),
                  if (_items.isEmpty)
                    const EmptyState(message: 'Không có thông báo', icon: Icons.notifications_none)
                  else
                    ..._items.map((item) => SocialPanel(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              item['read'] == true ? Icons.notifications_none : Icons.notifications_active,
                              color: item['read'] == true ? Colors.white38 : Colors.pinkAccent,
                            ),
                            title: Text('${item['title'] ?? item['type'] ?? 'Thông báo'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            subtitle: Text('${item['content'] ?? item['message'] ?? ''}\n${timeLabel(item['createdAt']?.toString())}', style: const TextStyle(color: Colors.white60)),
                            isThreeLine: true,
                            onTap: () async {
                              final id = item['id'];
                              if (id != null) {
                                await SocialApi.put('/notifications/$id/read');
                                _load();
                              }
                            },
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.white54),
                              onPressed: () async {
                                final id = item['id'];
                                if (id != null) {
                                  await SocialApi.delete('/notifications/$id');
                                  _load();
                                }
                              },
                            ),
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}
