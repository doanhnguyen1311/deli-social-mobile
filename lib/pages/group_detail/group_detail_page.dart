import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class GroupDetailPage extends StatefulWidget {
  final String groupId;
  final Map<String, dynamic>? initialGroup;

  const GroupDetailPage({super.key, required this.groupId, this.initialGroup});

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  Map<String, dynamic>? _group;
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _pending = [];
  bool _loading = true;
  bool _busy = false;
  String? _error;
  int _tab = 0;

  bool get _isAdmin {
    final role = '${_group?['role'] ?? ''}'.toUpperCase();
    return role == 'ADMIN' || role == 'MODERATOR';
  }

  @override
  void initState() {
    super.initState();
    _group = widget.initialGroup;
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final id = widget.groupId;
      final results = await Future.wait<dynamic>([
        SocialApi.get('/groups/$id'),
        SocialApi.get('/groups/$id/users'),
      ]);
      final group = SocialApi.map(results[0]);
      final usersPayload = SocialApi.map(results[1]);
      var pending = <Map<String, dynamic>>[];
      final role = '${group['role'] ?? ''}'.toUpperCase();
      if (role == 'ADMIN' || role == 'MODERATOR') {
        pending = SocialApi.list(
          await SocialApi.get('/groups/all-pending/$id'),
        );
      }
      if (!mounted) return;
      setState(() {
        _group = group.isEmpty ? _group : group;
        _members = _normaliseMembers(usersPayload);
        _pending = pending;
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

  List<Map<String, dynamic>> _normaliseMembers(Map<String, dynamic> payload) {
    final info = payload['user-info'];
    if (info is List) {
      return info
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    final moderators = payload['user-moderator'];
    if (moderators is List) {
      return moderators
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (payload.isNotEmpty) {
      return payload.entries
          .map(
            (entry) => <String, dynamic>{
              'name': entry.key,
              'role': entry.value,
            },
          )
          .toList();
    }
    return [];
  }

  Future<void> _toggleMembership() async {
    final group = _group;
    if (group == null || group['id'] == null || _busy) return;
    setState(() => _busy = true);
    try {
      final id = group['id'];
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
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _respond(Map<String, dynamic> item, String response) async {
    final id = _group?['id'] ?? widget.groupId;
    final target = item['id'] ?? item['userId'];
    if (target == null) return;
    setState(() => _busy = true);
    try {
      await SocialApi.get('/groups/response-join/$id', {
        'targetUserId': '$target',
        'response': response,
      });
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;
    return Scaffold(
      backgroundColor: const Color(0xFF171020),
      appBar: AppBar(
        title: Text('${group?['name'] ?? 'Nhóm'}'),
        backgroundColor: const Color(0xFF21182F),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading && group == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && group == null
          ? _errorView()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _header(group),
                  const SizedBox(height: 12),
                  if (_error != null) _inlineError(),
                  _tabs(),
                  const SizedBox(height: 12),
                  if (_tab == 0) _about(group) else _membersView(),
                ],
              ),
            ),
    );
  }

  Widget _header(Map<String, dynamic>? group) {
    final joined = group?['joined'] == true;
    final pending = group?['pending'] == true;
    return SocialPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.deepPurple,
                child: Text(initials('${group?['name'] ?? 'G'}')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${group?['name'] ?? 'Nhóm'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${group?['memberCount'] ?? _members.length} thành viên',
                      style: const TextStyle(color: Colors.white60),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: _busy || (pending && !joined)
                    ? null
                    : _toggleMembership,
                child: Text(
                  joined
                      ? 'Rời nhóm'
                      : pending
                      ? 'Đã gửi'
                      : 'Tham gia',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${group?['description'] ?? 'Chưa có mô tả'}',
            style: const TextStyle(color: Colors.white70),
          ),
          if (_isAdmin && _pending.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${_pending.length} yêu cầu đang chờ duyệt',
              style: const TextStyle(color: Colors.amberAccent),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tabs() => Row(
    children: [
      Expanded(child: _tabButton('Giới thiệu', 0)),
      Expanded(child: _tabButton('Thành viên', 1)),
    ],
  );

  Widget _tabButton(String label, int index) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: FilledButton.tonal(
      style: FilledButton.styleFrom(
        backgroundColor: _tab == index
            ? Colors.pinkAccent
            : const Color(0xFF302342),
      ),
      onPressed: () => setState(() => _tab = index),
      child: Text(label),
    ),
  );

  Widget _about(Map<String, dynamic>? group) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SocialPanel(
        child: _infoRow(
          Icons.lock_outline,
          group?['isPrivate'] == true ? 'Nhóm riêng tư' : 'Nhóm công khai',
        ),
      ),
      const SizedBox(height: 8),
      SocialPanel(
        child: _infoRow(
          Icons.rule,
          'Quyền tham gia: ${group?['joinPolicy'] ?? 'OPEN'}',
        ),
      ),
      const SizedBox(height: 8),
      if (group?['joined'] == true)
        SocialPanel(
          child: _infoRow(Icons.check_circle_outline, 'Bạn là thành viên nhóm'),
        ),
    ],
  );

  Widget _membersView() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_members.isEmpty)
        const EmptyState(
          message: 'Chưa có dữ liệu thành viên',
          icon: Icons.people_outline,
        ),
      ..._members.map(_memberTile),
      if (_isAdmin && _pending.isNotEmpty) ...[
        const SizedBox(height: 16),
        const Text(
          'Yêu cầu tham gia',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ..._pending.map(_pendingTile),
      ],
    ],
  );

  Widget _memberTile(Map<String, dynamic> member) {
    final name = '${member['name'] ?? member['userId'] ?? 'Thành viên'}';
    return SocialPanel(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(child: Text(initials(name))),
        title: Text(name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          '${member['role'] ?? 'MEMBER'}',
          style: const TextStyle(color: Colors.white54),
        ),
      ),
    );
  }

  Widget _pendingTile(Map<String, dynamic> item) {
    final name =
        '${item['name'] ?? item['userId'] ?? item['id'] ?? 'Người dùng'}';
    return SocialPanel(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(child: Text(initials(name))),
        title: Text(name, style: const TextStyle(color: Colors.white)),
        trailing: Wrap(
          children: [
            IconButton(
              onPressed: _busy ? null : () => _respond(item, 'accept'),
              icon: const Icon(Icons.check, color: Colors.greenAccent),
            ),
            IconButton(
              onPressed: _busy ? null : () => _respond(item, 'reject'),
              icon: const Icon(Icons.close, color: Colors.redAccent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) => Row(
    children: [
      Icon(icon, color: Colors.pinkAccent),
      const SizedBox(width: 10),
      Text(text, style: const TextStyle(color: Colors.white70)),
    ],
  );

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, color: Colors.white54, size: 44),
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
  );

  Widget _inlineError() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
  );
}
