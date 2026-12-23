import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/pages/group_detail/group_detail_page.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key});

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<Map<String, dynamic>> _groups = [];
  List<Map<String, dynamic>> _myGroups = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted)
      setState(() {
        _loading = true;
        _error = null;
      });
    try {
      final res = await Future.wait([
        SocialApi.get('/groups/social'),
        SocialApi.get('/groups/my'),
      ]);
      if (!mounted) return;
      setState(() {
        _groups = SocialApi.list(res[0]);
        _myGroups = SocialApi.list(res[1]);
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
    }
  }

  Future<void> _createGroup() async {
    final name = TextEditingController();
    final description = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF21182F),
        title: const Text('Tạo nhóm', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Tên nhóm'),
            ),
            TextField(
              controller: description,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Mô tả'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tạo'),
          ),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await SocialApi.post(
        '/groups',
        body: {
          'group': {
            'name': name.text.trim(),
            'description': description.text.trim(),
            'type': 'SOCIAL',
            'isPrivate': false,
            'joinPolicy': 'OPEN',
          },
          'memberIds': [],
        },
      );
      _load();
    }
  }

  Future<void> _toggleJoin(Map<String, dynamic> group) async {
    final id = group['id'];
    if (id == null) return;
    if (group['joined'] == true) {
      await SocialApi.delete('/groups/leave/$id');
    } else {
      await SocialApi.post(
        '/groups/join',
        body: {
          'groupId': id,
          'reason': '',
          'inviteType': 'LINK',
          'inviterId': '',
        },
      );
    }
    _load();
  }

  Future<void> _openGroup(Map<String, dynamic> group) async {
    final id = group['id'];
    if (id == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GroupDetailPage(groupId: '$id', initialGroup: group),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: _createGroup,
        backgroundColor: Colors.pinkAccent,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tabs,
            indicatorColor: Colors.pinkAccent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(text: 'Khám phá'),
              Tab(text: 'Nhóm của tôi'),
            ],
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.pinkAccent),
                  )
                : _error != null
                ? _GroupError(message: _error!, onRetry: _load)
                : TabBarView(
                    controller: _tabs,
                    children: [_list(_groups), _list(_myGroups)],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _list(List<Map<String, dynamic>> groups) {
    if (groups.isEmpty)
      return const EmptyState(
        message: 'Chưa có nhóm',
        icon: Icons.groups_outlined,
      );
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: groups.length,
        itemBuilder: (context, index) {
          final group = groups[index];
          return SocialPanel(
            child: ListTile(
              onTap: () => _openGroup(group),
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: Colors.deepPurple,
                child: Text(initials('${group['name'] ?? 'G'}')),
              ),
              title: Text(
                '${group['name'] ?? 'Nhóm'}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                '${group['description'] ?? ''}\n${group['memberCount'] ?? 0} thành viên',
                style: const TextStyle(color: Colors.white60),
              ),
              isThreeLine: true,
              trailing: FilledButton.tonal(
                onPressed: () => _toggleJoin(group),
                child: Text(
                  group['joined'] == true
                      ? 'Rời'
                      : group['pending'] == true
                      ? 'Đã gửi'
                      : 'Tham gia',
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GroupError extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _GroupError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, color: Colors.white54, size: 44),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    ),
  );
}
