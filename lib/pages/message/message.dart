import 'dart:async';
import 'dart:io';
import 'package:deli_social_mobile/service/message/message-service.dart';
import 'package:deli_social_mobile/service/notifications/push_notification_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:deli_social_mobile/pages/social/widgets.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<Map<String, dynamic>> _privateConversations = [];
  List<Map<String, dynamic>> _groupConversations = [];
  bool _loading = true;
  String? _error;
  String? get _currentUserId => ChatService.userId;
  late final StreamSubscription _updates;
  late final AppLifecycleListener _lifecycle;
  Timer? _refresh;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _updates = ChatService.events.listen((_) => _scheduleLoad());
    ChatService.connected.addListener(_scheduleLoad);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _scheduleLoad();
        if (!ChatService.connected.value) _connect();
      },
    );
    _connect();
    _load();
  }

  Future<void> _connect() async {
    try {
      await ChatService.connect();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không kết nối được máy chủ tin nhắn.');
      }
    }
  }

  void _scheduleLoad() {
    if (!mounted || !ChatService.connected.value) return;
    _refresh?.cancel();
    _refresh = Timer(const Duration(milliseconds: 350), _load);
  }

  @override
  void dispose() {
    _refresh?.cancel();
    _updates.cancel();
    _lifecycle.dispose();
    ChatService.connected.removeListener(_scheduleLoad);
    ChatService.disconnect();
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final res = await Future.wait([
        SocialApi.get('/api/messages/conversations'),
        SocialApi.get('/api/messages/group-conversations'),
      ]);
      if (!mounted || request != _request) return;
      setState(() {
        _privateConversations = SocialApi.list(res[0]);
        _groupConversations = SocialApi.list(res[1]);
        _loading = false;
        _error = null;
      });
      for (final group in _groupConversations) {
        ChatService.subscribeGroup('${group['groupId']}');
      }
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = 'Không tải được cuộc trò chuyện.';
      });
    }
  }

  void _openPrivate(Map<String, dynamic> item) {
    final id =
        (item['userId'] ?? item['id'] ?? item['receiverId'] ?? item['senderId'])
            ?.toString();
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatThreadPage(
          title: conversationTitle(item, _currentUserId),
          id: id,
          isGroup: false,
        ),
      ),
    ).then((_) => _scheduleLoad());
  }

  void _openGroup(Map<String, dynamic> item) {
    final id = (item['groupId'] ?? item['id'])?.toString();
    if (id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatThreadPage(
          title: '${item['groupName'] ?? item['name'] ?? 'Nhóm'}',
          id: id,
          isGroup: true,
        ),
      ),
    ).then((_) => _scheduleLoad());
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
            tabs: const [
              Tab(text: 'Riêng tư'),
              Tab(text: 'Nhóm'),
            ],
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.pinkAccent),
                  )
                : _error != null
                ? _ErrorRetry(message: _error!, onRetry: _load)
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _list(_privateConversations, _openPrivate),
                      _list(_groupConversations, _openGroup),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _list(
    List<Map<String, dynamic>> items,
    void Function(Map<String, dynamic>) open,
  ) {
    if (items.isEmpty) {
      return const EmptyState(
        message: 'Chưa có cuộc trò chuyện',
        icon: Icons.forum_outlined,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final title =
              item['groupName']?.toString() ??
              conversationTitle(item, _currentUserId);
          return SocialPanel(
            child: ListTile(
              onTap: () => open(item),
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: Colors.pinkAccent,
                child: Text(initials(title)),
              ),
              title: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                switch (item['lastMessageType']) {
                  'IMAGE' => 'Ảnh',
                  'VIDEO' => 'Video',
                  _ => '${item['lastMessage'] ?? item['content'] ?? ''}',
                },
                style: const TextStyle(color: Colors.white60),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: item['unreadCount'] == null || item['unreadCount'] == 0
                  ? null
                  : CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.redAccent,
                      child: Text(
                        '${item['unreadCount']}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;
  const _ErrorRetry({required this.message, required this.onRetry});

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

class ChatThreadPage extends StatefulWidget {
  final String title;
  final String id;
  final bool isGroup;

  const ChatThreadPage({
    super.key,
    required this.title,
    required this.id,
    required this.isGroup,
  });

  @override
  State<ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<ChatThreadPage> {
  final _controller = TextEditingController();
  final _messages = <Map<String, dynamic>>[];
  late final StreamSubscription _updates;
  late final AppLifecycleListener _lifecycle;
  Map<String, String>? _headers;
  bool _sending = false;
  bool _loadFailed = false;
  bool _loading = true;
  File? _file;
  bool _video = false;
  String? _uploaded;
  int _revision = 0;
  bool get _visible =>
      mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    if (widget.isGroup) ChatService.subscribeGroup(widget.id);
    PushNotificationService.instance.isViewing = _isViewing;
    _updates = ChatService.events.listen((message) {
      if (!mounted ||
          !ChatService.belongsTo(
            message,
            ChatService.userId,
            widget.id,
            widget.isGroup,
          )) {
        return;
      }
      if (_messages.any((m) => m['id'] == message['id'])) return;
      setState(() => _merge([message]));
      if (_visible && message['senderId'] != ChatService.userId) _markRead();
    });
    ChatService.connected.addListener(_connectionChanged);
    _lifecycle = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    if (PushNotificationService.instance.isViewing == _isViewing) {
      PushNotificationService.instance.isViewing = null;
    }
    _lifecycle.dispose();
    _updates.cancel();
    ChatService.connected.removeListener(_connectionChanged);
    _controller.dispose();
    super.dispose();
  }

  bool _isViewing(String id, bool group) =>
      _visible && widget.id == id && widget.isGroup == group;

  void _connectionChanged() {
    if (ChatService.connected.value) _load();
  }

  void _merge(List<Map<String, dynamic>> incoming) {
    final byId = {
      for (final m in [..._messages, ...incoming])
        if (m['id'] is int) m['id'] as int: m,
    };
    _messages
      ..clear()
      ..addAll(byId.values);
    _messages.sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
  }

  Future<void> _load() async {
    final revision = ++_revision;
    final path = widget.isGroup ? 'group' : 'private-message';
    try {
      final headers = await SocialApi.headers(json: false);
      final data = SocialApi.list(
        await SocialApi.get('/api/messages/$path/${widget.id}'),
      );
      if (!mounted || revision != _revision) return;
      setState(() {
        _headers = headers;
        _merge(data);
        _loadFailed = false;
        _loading = false;
      });
      if (_visible && data.isNotEmpty) _markRead();
    } catch (_) {
      if (mounted && revision == _revision) {
        setState(() {
          _loadFailed = true;
          _loading = false;
        });
      }
    }
  }

  Future<void> _markRead() async {
    final path = widget.isGroup
        ? 'group/${widget.id}/mark-read'
        : 'mark-read/from-sender/${widget.id}';
    try {
      await SocialApi.post('/api/messages/$path');
    } catch (_) {
      debugPrint('Không đồng bộ được trạng thái đã đọc.');
    }
  }

  void _notice(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _pick(bool video) async {
    try {
      final picker = ImagePicker();
      final selected = video
          ? await picker.pickVideo(source: ImageSource.gallery)
          : await picker.pickImage(source: ImageSource.gallery);
      if (selected == null || !mounted) return;
      if (await selected.length() > 25 * 1024 * 1024) {
        return _notice('Tệp tối đa 25 MB.');
      }
      if (video && !selected.path.toLowerCase().endsWith('.mp4')) {
        return _notice('Hãy chọn video MP4.');
      }
      if (mounted) {
        setState(() {
          _file = File(selected.path);
          _video = video;
          _uploaded = null;
        });
      }
    } catch (_) {
      _notice('Không mở được tệp. Hãy chọn lại.');
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (_sending || (text.isEmpty && _file == null)) return;
    if (!ChatService.connected.value) {
      return _notice('Đang kết nối lại. Tin nhắn chưa gửi.');
    }
    if (text.runes.length > 255 && !widget.isGroup) {
      return _notice('Tin nhắn riêng tối đa 255 ký tự.');
    }
    setState(() => _sending = true);
    try {
      if (_file != null) {
        _uploaded ??= await ChatService.upload(_file!, widget.id);
        if (!mounted) return;
        await ChatService.send(
          widget.id,
          widget.isGroup,
          mediaId: _uploaded,
          video: _video,
        );
        if (!mounted) return;
        setState(() {
          _file = null;
          _uploaded = null;
        });
      }
      if (text.isNotEmpty) {
        await ChatService.send(widget.id, widget.isGroup, text: text);
        if (mounted) _controller.clear();
      }
    } on FormatException catch (e) {
      _notice(e.message);
    } on TimeoutException {
      _notice('Chưa nhận được xác nhận. Kiểm tra lịch sử trước khi gửi lại.');
      if (mounted) _load();
    } catch (_) {
      _notice('Gửi thất bại. Kiểm tra kết nối và thử lại.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _bubble(Map<String, dynamic> msg) {
    final mine = msg['senderId'] == ChatService.userId;
    final video = msg['type'] == 'VIDEO';
    final media = msg['contentMedia']?.toString();
    final text = '${msg['content'] ?? ''}';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: mine ? const Color(0xFF993063) : const Color(0xFF302342),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isGroup && !mine)
              Text(
                '${msg['senderName'] ?? ''}',
                style: const TextStyle(
                  color: Colors.pinkAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (media != null && media.isNotEmpty && _headers != null)
              _attachment(video: video, id: media),
            if (text.isNotEmpty && text != media)
              Text(text, style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _attachment({required bool video, String? id, File? file}) {
    final uri = id == null
        ? null
        : SocialApi.uri('/media/content/${Uri.encodeComponent(id)}');
    Widget image() => file != null
        ? Image.file(file, fit: BoxFit.contain, errorBuilder: _imageError)
        : Image.network(
            uri.toString(),
            headers: _headers,
            fit: BoxFit.contain,
            errorBuilder: _imageError,
          );
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(video ? 'Video' : 'Ảnh'),
            ),
            body: Center(
              child: video
                  ? _Video(file: file, url: uri, headers: _headers ?? const {})
                  : InteractiveViewer(maxScale: 5, child: image()),
            ),
          ),
        ),
      ),
      child: video
          ? const Padding(
              padding: EdgeInsets.all(10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_circle_fill, size: 38, color: Colors.white),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Xem video',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: image(),
            ),
    );
  }

  Widget _imageError(BuildContext context, Object error, StackTrace? stack) =>
      const Text('Không tải được ảnh', style: TextStyle(color: Colors.white70));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF171120),
    appBar: AppBar(
      title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      backgroundColor: const Color(0xFF21182F),
      foregroundColor: Colors.white,
    ),
    body: SafeArea(
      child: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: ChatService.connected,
            builder: (_, online, _) => online
                ? const SizedBox.shrink()
                : TextButton.icon(
                    onPressed: () async {
                      try {
                        await ChatService.connect();
                      } catch (_) {
                        _notice('Không kết nối được. Hãy đăng nhập lại.');
                      }
                    },
                    icon: const Icon(Icons.sync),
                    label: const Text(
                      'Đang kết nối… Chạm để thử lại',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
          ),
          if (_loadFailed)
            TextButton(
              onPressed: _load,
              child: const Text('Tải lại lịch sử tin nhắn'),
            ),
          Expanded(
            child: _loading && _messages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (_, index) => _bubble(_messages[index]),
                  ),
          ),
          if (_sending) const LinearProgressIndicator(),
          if (_file != null)
            SizedBox(
              height: 80,
              child: Row(
                children: [
                  Expanded(
                    child: _attachment(video: _video, file: _file),
                  ),
                  IconButton(
                    tooltip: 'Bỏ tệp',
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: _sending
                        ? null
                        : () => setState(() {
                            _file = null;
                            _uploaded = null;
                          }),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              IconButton(
                tooltip: 'Chọn ảnh',
                onPressed: _sending ? null : () => _pick(false),
                icon: const Icon(
                  Icons.photo_outlined,
                  color: Colors.pinkAccent,
                ),
              ),
              IconButton(
                tooltip: 'Chọn video MP4',
                onPressed: _sending ? null : () => _pick(true),
                icon: const Icon(
                  Icons.videocam_outlined,
                  color: Colors.pinkAccent,
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  readOnly: _sending,
                  minLines: 1,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Nhập tin nhắn…',
                    hintStyle: TextStyle(color: Colors.white54),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Gửi',
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send, color: Colors.pinkAccent),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Video extends StatefulWidget {
  final File? file;
  final Uri? url;
  final Map<String, String> headers;
  const _Video({this.file, this.url, required this.headers});
  @override
  State<_Video> createState() => _VideoState();
}

class _VideoState extends State<_Video> {
  late final VideoPlayerController _player = widget.file != null
      ? VideoPlayerController.file(widget.file!)
      : VideoPlayerController.networkUrl(
          widget.url!,
          httpHeaders: widget.headers,
        );
  late final Future<void> _ready = _player.initialize().then((_) {
    if (mounted) _player.play();
  });

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ready,
    builder: (_, snapshot) {
      if (snapshot.hasError) {
        return const Text(
          'Không mở được video',
          style: TextStyle(color: Colors.white),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return const CircularProgressIndicator();
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: AspectRatio(
              aspectRatio: _player.value.aspectRatio,
              child: VideoPlayer(_player),
            ),
          ),
          VideoProgressIndicator(_player, allowScrubbing: true),
          ValueListenableBuilder(
            valueListenable: _player,
            builder: (_, value, _) => IconButton(
              tooltip: value.isPlaying ? 'Tạm dừng' : 'Phát',
              onPressed: value.isPlaying ? _player.pause : _player.play,
              icon: Icon(
                value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
              ),
            ),
          ),
        ],
      );
    },
  );
}
