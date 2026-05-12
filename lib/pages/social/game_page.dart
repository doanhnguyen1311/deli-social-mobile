import 'dart:math';

import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  List<Map<String, dynamic>> _words = [];
  List<Map<String, dynamic>> _decks = [];
  List<Map<String, dynamic>> _leaderboard = [];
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
        SocialApi.get('/words/my'),
        SocialApi.get('/decks/my'),
        SocialApi.get('/leaderboard/all'),
      ]);
      if (!mounted) return;
      setState(() {
        _words = SocialApi.list(res[0]);
        _decks = SocialApi.list(res[1]);
        _leaderboard = SocialApi.list(res[2]);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createWord() async {
    final word = TextEditingController();
    final meaning = TextEditingController();
    final example = TextEditingController();
    final ok = await _form('Tạo từ mới', [
      _field(word, 'Từ vựng'),
      _field(meaning, 'Nghĩa'),
      _field(example, 'Ví dụ'),
    ]);
    if (ok == true && word.text.trim().isNotEmpty) {
      await SocialApi.post('/words', body: {
        'word': word.text.trim(),
        'meaning': meaning.text.trim(),
        'example': example.text.trim(),
      });
      _load();
    }
  }

  Future<void> _createDeck() async {
    final name = TextEditingController();
    final description = TextEditingController();
    final ok = await _form('Tạo bộ thẻ', [_field(name, 'Tên bộ'), _field(description, 'Mô tả')]);
    if (ok == true && name.text.trim().isNotEmpty) {
      await SocialApi.post('/decks', body: {'name': name.text.trim(), 'description': description.text.trim()});
      _load();
    }
  }

  Future<bool?> _form(String title, List<Widget> fields) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF21182F),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: Column(mainAxisSize: MainAxisSize.min, children: fields),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Lưu')),
        ],
      ),
    );
  }

  Widget _field(TextEditingController controller, String label) {
    return TextField(controller: controller, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: label));
  }

  Future<void> _startQuickChallenge() async {
    final publicWords = SocialApi.list(await SocialApi.get('/words/public'));
    final pool = publicWords.isNotEmpty ? publicWords : _words;
    if (pool.isEmpty || !mounted) return;
    pool.shuffle(Random());
    int score = 0;
    for (final word in pool.take(5)) {
      final answer = TextEditingController();
      final ok = await _form('${word['word'] ?? word['term'] ?? 'Từ'}', [_field(answer, 'Nhập nghĩa')]);
      if (ok == true && answer.text.trim().isNotEmpty) score += 10;
    }
    await SocialApi.post('/leaderboard/update', params: {'score': '$score'});
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.pinkAccent,
        onPressed: _tabs.index == 0 ? _createWord : _tabs.index == 1 ? _createDeck : _startQuickChallenge,
        icon: const Icon(Icons.add),
        label: Text(_tabs.index == 0 ? 'Từ' : _tabs.index == 1 ? 'Deck' : 'Chơi'),
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tabs,
            onTap: (_) => setState(() {}),
            indicatorColor: Colors.pinkAccent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: const [Tab(text: 'Words'), Tab(text: 'Decks'), Tab(text: 'Rank')],
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Colors.pinkAccent))
                : TabBarView(
                    controller: _tabs,
                    children: [_wordList(), _deckList(), _rankList()],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _wordList() {
    if (_words.isEmpty) return const EmptyState(message: 'Chưa có từ vựng', icon: Icons.text_fields);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: _words.length,
      itemBuilder: (_, i) {
        final item = _words[i];
        return SocialPanel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${item['word'] ?? item['term'] ?? ''}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            subtitle: Text('${item['meaning'] ?? item['definition'] ?? item['example'] ?? ''}', style: const TextStyle(color: Colors.white60)),
            trailing: IconButton(
              icon: const Icon(Icons.public, color: Colors.white54),
              onPressed: () => SocialApi.post('/words/${item['id']}/request-public'),
            ),
          ),
        );
      },
    );
  }

  Widget _deckList() {
    if (_decks.isEmpty) return const EmptyState(message: 'Chưa có deck', icon: Icons.style_outlined);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: _decks.length,
      itemBuilder: (_, i) {
        final item = _decks[i];
        return SocialPanel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.style, color: Colors.pinkAccent),
            title: Text('${item['name'] ?? ''}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            subtitle: Text('${item['description'] ?? ''}\n${item['wordCount'] ?? 0} từ', style: const TextStyle(color: Colors.white60)),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.play_arrow, color: Colors.greenAccent),
              onPressed: () => SocialApi.post('/games/start', params: {'deckId': '${item['id']}'}),
            ),
          ),
        );
      },
    );
  }

  Widget _rankList() {
    if (_leaderboard.isEmpty) return const EmptyState(message: 'Chưa có bảng xếp hạng', icon: Icons.leaderboard_outlined);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: _leaderboard.length,
      itemBuilder: (_, i) {
        final item = _leaderboard[i];
        return SocialPanel(
          child: ListTile(
            leading: CircleAvatar(backgroundColor: i < 3 ? Colors.amber : Colors.deepPurple, child: Text('${i + 1}')),
            title: Text('${item['username'] ?? item['accountId'] ?? 'Người chơi'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            trailing: Text('${item['score'] ?? item['bestScore'] ?? 0}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.w800)),
          ),
        );
      },
    );
  }
}
