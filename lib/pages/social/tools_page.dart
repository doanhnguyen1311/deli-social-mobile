import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class ToolsPage extends StatefulWidget {
  const ToolsPage({super.key});

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  final TextEditingController _prompt = TextEditingController();
  final TextEditingController _replyMessage = TextEditingController();
  String _botAnswer = '';
  Map<String, dynamic> _overview = {};
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _adminGroups = [];
  bool _loadingAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadAdmin();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _prompt.dispose();
    _replyMessage.dispose();
    super.dispose();
  }

  Future<void> _loadAdmin() async {
    setState(() => _loadingAdmin = true);
    try {
      final res = await Future.wait([
        SocialApi.get('/admin/overview'),
        SocialApi.get('/admin/users', {'page': '0', 'size': '20'}),
        SocialApi.get('/admin/groups'),
      ]);
      if (!mounted) return;
      setState(() {
        _overview = SocialApi.map(res[0]);
        _users = SocialApi.list(res[1]);
        _adminGroups = SocialApi.list(res[2]);
        _loadingAdmin = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingAdmin = false);
    }
  }

  Future<void> _askBot() async {
    final text = _prompt.text.trim();
    if (text.isEmpty) return;
    setState(() => _botAnswer = 'Đang trả lời...');
    try {
      final decoded = await SocialApi.post('/ai-generate', body: {'prompt': text, 'type': 'chat'});
      final data = SocialApi.payload(decoded);
      setState(() => _botAnswer = data?.toString() ?? 'Không có phản hồi');
    } catch (e) {
      setState(() => _botAnswer = '$e');
    }
  }

  Future<void> _smartReply() async {
    final text = _replyMessage.text.trim();
    if (text.isEmpty) return;
    try {
      final decoded = await SocialApi.post('/ai/reply-suggestions', body: {
        'message': text,
        'conversation_context': [],
        'relationship': 'friend',
        'user_style': 'casual',
      });
      final data = SocialApi.map(decoded);
      final replies = data['suggested_replies'];
      setState(() => _botAnswer = replies is List ? replies.join('\n') : data.toString());
    } catch (e) {
      setState(() => _botAnswer = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          TabBar(
            controller: _tabs,
            indicatorColor: Colors.pinkAccent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: const [Tab(text: 'AI'), Tab(text: 'Admin'), Tab(text: 'System')],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_aiTab(), _adminTab(), _systemTab()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _aiTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        const SectionTitle(title: 'ChatBot', icon: Icons.smart_toy_outlined),
        SocialPanel(
          child: Column(
            children: [
              TextField(
                controller: _prompt,
                minLines: 2,
                maxLines: 5,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Nhập prompt...', hintStyle: TextStyle(color: Colors.white54)),
              ),
              Align(alignment: Alignment.centerRight, child: FilledButton.icon(onPressed: _askBot, icon: const Icon(Icons.send), label: const Text('Gửi'))),
            ],
          ),
        ),
        const SectionTitle(title: 'Smart reply', icon: Icons.auto_awesome),
        SocialPanel(
          child: Column(
            children: [
              TextField(
                controller: _replyMessage,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Tin nhắn cần gợi ý trả lời', hintStyle: TextStyle(color: Colors.white54)),
              ),
              Align(alignment: Alignment.centerRight, child: FilledButton.tonalIcon(onPressed: _smartReply, icon: const Icon(Icons.bolt), label: const Text('Gợi ý'))),
            ],
          ),
        ),
        if (_botAnswer.isNotEmpty) SocialPanel(child: Text(_botAnswer, style: const TextStyle(color: Colors.white, height: 1.4))),
      ],
    );
  }

  Widget _adminTab() {
    if (_loadingAdmin) return const Center(child: CircularProgressIndicator(color: Colors.pinkAccent));
    return RefreshIndicator(
      onRefresh: _loadAdmin,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          const SectionTitle(title: 'Admin overview', icon: Icons.admin_panel_settings_outlined),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _overview.entries
                .map((e) => Chip(
                      label: Text('${e.key}: ${e.value}'),
                      backgroundColor: const Color(0xFF302342),
                      labelStyle: const TextStyle(color: Colors.white),
                    ))
                .toList(),
          ),
          SectionTitle(title: 'Người dùng', icon: Icons.people_outline, trailing: '${_users.length}'),
          ..._users.map((user) => SocialPanel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(displayName(user), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  subtitle: Text('${user['email'] ?? user['status'] ?? ''}', style: const TextStyle(color: Colors.white60)),
                  trailing: PopupMenuButton<String>(
                    color: const Color(0xFF302342),
                    icon: const Icon(Icons.more_vert, color: Colors.white),
                    onSelected: (status) async {
                      await SocialApi.patch('/admin/users/${user['id']}/status', body: {'status': status});
                      _loadAdmin();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'ACTIVE', child: Text('ACTIVE')),
                      PopupMenuItem(value: 'LOCKED', child: Text('LOCKED')),
                      PopupMenuItem(value: 'DISABLED', child: Text('DISABLED')),
                    ],
                  ),
                ),
              )),
          SectionTitle(title: 'Nhóm', icon: Icons.groups_outlined, trailing: '${_adminGroups.length}'),
          ..._adminGroups.map((group) => SocialPanel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${group['name'] ?? ''}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  subtitle: Text('${group['memberCount'] ?? 0} thành viên', style: const TextStyle(color: Colors.white60)),
                  trailing: Switch(
                    value: group['deleted'] == true,
                    onChanged: (value) async {
                      await SocialApi.patch('/admin/groups/${group['id']}/deleted', body: {'deleted': value});
                      _loadAdmin();
                    },
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _systemTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: const [
        SectionTitle(title: 'Chức năng đã đồng bộ', icon: Icons.check_circle_outline),
        SocialPanel(child: Text('Feed, story, post, comments, friends, people search, groups, messages, notifications, watch/media, game deck/word/leaderboard, AI smart reply/chatbot, admin overview/users/groups và settings.', style: TextStyle(color: Colors.white70, height: 1.4))),
      ],
    );
  }
}
