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
      final decoded = await SocialApi.get('/notifications');
      if (mounted) {
        setState(() {
          _items = SocialApi.list(decoded);
          _loading = false;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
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
          ? const Center(
              child: CircularProgressIndicator(color: Colors.pinkAccent),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      color: Colors.white54,
                      size: 44,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  SectionTitle(
                    title: 'Thông báo',
                    icon: Icons.notifications_active_outlined,
                    trailing: '${_items.length}',
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _readAll,
                      icon: const Icon(Icons.done_all),
                      label: const Text('Đánh dấu đã đọc'),
                    ),
                  ),
                  if (_items.isEmpty)
                    const EmptyState(
                      message: 'Không có thông báo',
                      icon: Icons.notifications_none,
                    )
                  else
                    ..._items.map(
                      (item) => SocialPanel(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            item['read'] == true
                                ? Icons.notifications_none
                                : Icons.notifications_active,
                            color: item['read'] == true
                                ? Colors.white38
                                : Colors.pinkAccent,
                          ),
                          title: Text(
                            '${item['title'] ?? item['type'] ?? 'Thông báo'}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${item['content'] ?? item['message'] ?? ''}\n${timeLabel(item['createdAt']?.toString())}',
                            style: const TextStyle(color: Colors.white60),
                          ),
                          isThreeLine: true,
                          onTap: () async {
                            final id = item['id'];
                            if (id != null) {
                              await SocialApi.put('/notifications/$id/read');
                              _load();
                            }
                          },
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.white54,
                            ),
                            onPressed: () async {
                              final id = item['id'];
                              if (id != null) {
                                await SocialApi.delete('/notifications/$id');
                                _load();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
