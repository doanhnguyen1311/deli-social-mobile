import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key});

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<Map<String, dynamic>> _groups = [];
  List<Map<String, dynamic>> _myGroups = [];
  bool _loading = true;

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
    setState(() => _loading = true);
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
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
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
            TextField(controller: name, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Tên nhóm')),
            TextField(controller: description, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Mô tả')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Tạo')),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await SocialApi.post('/groups', body: {
        'group': {
          'name': name.text.trim(),
          'description': description.text.trim(),
          'type': 'SOCIAL',
          'isPrivate': false,
          'joinPolicy': 'OPEN',
        },
        'memberIds': [],
      });
      _load();
    }
  }

  Future<void> _toggleJoin(Map<String, dynamic> group) async {
    final id = group['id'];
    if (id == null) return;
    if (group['joined'] == true) {
      await SocialApi.delete('/groups/leave/$id');
    } else {
      await SocialApi.post('/groups/join', body: {
        'groupId': id,
        'reason': '',
        'inviteType': 'LINK',
        'inviterId': '',
      });
    }
    _load();
  }

  Future<void> _openGroup(Map<String, dynamic> group) async {
    final id = group['id'];
    if (id == null) return;
    final members = SocialApi.map(await SocialApi.get('/groups/$id/users'));
    final pending = SocialApi.list(await SocialApi.get('/groups/all-pending/$id'));
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1427),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            SectionTitle(title: '${group['name'] ?? 'Nhóm'}', icon: Icons.groups_rounded, trailing: '${group['memberCount'] ?? 0} thành viên'),
            Text('${group['description'] ?? 'Không có mô tả'}', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            const SectionTitle(title: 'Thành viên', icon: Icons.people_outline),
            ...members.entries.take(12).map((e) => ListTile(
                  leading: CircleAvatar(child: Text(initials(e.key))),
                  title: Text(e.key, style: const TextStyle(color: Colors.white)),
                  subtitle: Text('${e.value}', style: const TextStyle(color: Colors.white54)),
                )),
            if (pending.isNotEmpty) const SectionTitle(title: 'Yêu cầu chờ duyệt', icon: Icons.pending_actions),
            ...pending.map((item) => ListTile(
                  title: Text(displayName(item), style: const TextStyle(color: Colors.white)),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.greenAccent),
                        onPressed: () async {
                          await SocialApi.get('/groups/response-join/$id', {'targetUserId': '${item['id']}', 'response': 'accept'});
                          if (mounted) Navigator.pop(context);
                          _openGroup(group);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.redAccent),
                        onPressed: () async {
                          await SocialApi.get('/groups/response-join/$id', {'targetUserId': '${item['id']}', 'response': 'reject'});
                          if (mounted) Navigator.pop(context);
                          _openGroup(group);
                        },
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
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
            tabs: const [Tab(text: 'Khám phá'), Tab(text: 'Nhóm của tôi')],
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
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
    if (groups.isEmpty) return const EmptyState(message: 'Chưa có nhóm', icon: Icons.groups_outlined);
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
              title: Text('${group['name'] ?? 'Nhóm'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              subtitle: Text('${group['description'] ?? ''}\n${group['memberCount'] ?? 0} thành viên', style: const TextStyle(color: Colors.white60)),
              isThreeLine: true,
              trailing: FilledButton.tonal(
                onPressed: () => _toggleJoin(group),
                child: Text(group['joined'] == true ? 'Rời' : group['pending'] == true ? 'Đã gửi' : 'Tham gia'),
              ),
            ),
          );
        },
      ),
    );
  }
}
