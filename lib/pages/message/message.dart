import 'dart:convert';
import 'dart:io';
import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:deli_social_mobile/model/message/chat-message.dart';
import 'package:deli_social_mobile/model/message/message-display.dart';
import 'package:deli_social_mobile/service/message/message-service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:intl/intl.dart';
import 'package:stomp_dart_client/stomp_frame.dart';


class PrivateChatScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String? userAvatar;

  const PrivateChatScreen({
    Key? key,
    required this.userId,
    required this.userName,
    this.userAvatar,
  }) : super(key: key);

  @override
  State<PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  List<MessageDisplay> _messages = [];
  List<File> _selectedImages = [];

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSending = false;
  bool _showScrollDown = false;
  bool _isPartnerTyping = false;

  int _newMessageCount = 0;

  StompClient? _stompClient;
  String? _currentUserId;
  String? _currentUserName;

  @override
  void initState() {
    super.initState();
    _initializeChat();
    _scrollController.addListener(_onScroll);
  }

  Future<void> _initializeChat() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('userId');
    _currentUserName = prefs.getString('userName');

    await _loadMessages();
    _connectWebSocket();
  }

  // Kết nối WebSocket
  void _connectWebSocket() {
    _stompClient = StompClient(
      config: StompConfig(
        url: 'ws://$BASE_API/ws', // Thay URL thực tế
        onConnect: _onConnectCallback,
        onWebSocketError: (dynamic error) => print('WebSocket error: $error'),
      ),
    );
    _stompClient!.activate();
  }

  void _onConnectCallback(StompFrame frame) {
    // Subscribe tin nhắn TEXT
    _stompClient!.subscribe(
      destination: '/topic/messages/$_currentUserId',
      callback: (frame) {
        final message = ChatMessage.fromJson(jsonDecode(frame.body!));
        _handleIncomingMessage(message);
      },
    );

    // Subscribe tin nhắn IMAGE
    _stompClient!.subscribe(
      destination: '/topic/messages/media/$_currentUserId',
      callback: (frame) {
        final message = ChatMessage.fromJson(jsonDecode(frame.body!));
        _handleIncomingMessage(message);
      },
    );

    // Subscribe typing
    _stompClient!.subscribe(
      destination: '/topic/typing/${widget.userId}',
      callback: (frame) {
        final data = jsonDecode(frame.body!);
        if (data['senderId'] == widget.userId &&
            data['receiverId'] == _currentUserId) {
          setState(() {
            _isPartnerTyping = data['isTyping'] == true;
          });

          if (_isPartnerTyping) {
            Future.delayed(const Duration(seconds: 2), () {
              if (mounted) {
                setState(() => _isPartnerTyping = false);
              }
            });
          }
        }
      },
    );
  }

  Future<void> _handleIncomingMessage(ChatMessage message) async {
    // Kiểm tra tin nhắn có thuộc cuộc hội thoại này không
    final isForThisChat =
        message.senderId == widget.userId ||
        (message.receiverId == widget.userId &&
            message.senderId == _currentUserId);

    if (!isForThisChat) return;

    // Kiểm tra duplicate
    if (_messages.any((m) => m.id == message.id)) return;

    List<String> mediaUrls = [];
    if (message.type == 'IMAGE' && message.contentMedia != null) {
      final mediaIds = message.contentMedia!.split(',');
      for (var mediaId in mediaIds) {
        try {
          final url = await ChatService.presignView(mediaId.trim());
          if (url.isNotEmpty) mediaUrls.add(url);
        } catch (e) {
          print('Error loading media: $e');
        }
      }
    }

    setState(() {
      _messages.add(
        MessageDisplay(
          id: message.id,
          text: message.type == 'TEXT' ? message.content : '',
          isMe: message.senderId == _currentUserId,
          timestamp: message.timestamp,
          mediaUrls: mediaUrls,
          type: message.type,
        ),
      );
    });

    // Auto scroll nếu ở cuối
    if (_isNearBottom()) {
      _scrollToBottom();
    } else if (!_messages.last.isMe) {
      setState(() {
        _newMessageCount++;
        _showScrollDown = true;
      });
    }
  }

  // Load tin nhắn
  Future<void> _loadMessages() async {
    setState(() => _isLoading = true);

    final messages = await ChatService.getMessages(widget.userId);

    if (mounted) {
      setState(() {
        _messages = messages;
        _isLoading = false;
      });

      // Scroll xuống cuối khi load xong
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom(animate: false);
      });
    }
  }

  // Load tin nhắn cũ hơn
  Future<void> _loadMoreMessages() async {
    if (_isLoadingMore || _messages.isEmpty) return;

    setState(() => _isLoadingMore = true);

    final oldMessages = await ChatService.getMessagesBefore(
      widget.userId,
      _messages.first.id!,
    );

    if (mounted && oldMessages.isNotEmpty) {
      final currentScrollPosition = _scrollController.position.pixels;

      setState(() {
        _messages.insertAll(0, oldMessages);
        _isLoadingMore = false;
      });

      // Giữ vị trí scroll
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(
            _scrollController.position.maxScrollExtent -
                (_scrollController.position.maxScrollExtent -
                    currentScrollPosition),
          );
        }
      });
    } else {
      setState(() => _isLoadingMore = false);
    }
  }

  // Gửi tin nhắn
  Future<void> _sendMessage() async {
    if ((_messageController.text.trim().isEmpty && _selectedImages.isEmpty) ||
        _isSending ||
        _stompClient == null)
      return;

    setState(() => _isSending = true);

    try {
      String contentMedia = '';

      // Upload ảnh nếu có
      if (_selectedImages.isNotEmpty) {
        List<String> mediaIds = [];
        for (var image in _selectedImages) {
          final mediaId = await ChatService.uploadImage(image, _currentUserId!);
          if (mediaId != null) mediaIds.add(mediaId);
        }
        contentMedia = mediaIds.join(',');
      }

      final messageBody = ChatMessage(
        content: _messageController.text.trim(),
        senderId: _currentUserId!,
        senderName: _currentUserName!,
        receiverId: widget.userId,
        receiverName: widget.userName,
        status: 'SENT',
        type: _selectedImages.isNotEmpty ? 'IMAGE' : 'TEXT',
        timestamp: DateTime.now().toIso8601String(),
        contentMedia: contentMedia.isNotEmpty ? contentMedia : null,
      );

      // Gửi qua WebSocket
      _stompClient!.send(
        destination: '/app/chat',
        body: jsonEncode(messageBody.toJson()),
      );

      // Thêm tin nhắn vào UI ngay lập tức
      if (_messageController.text.trim().isNotEmpty) {
        setState(() {
          _messages.add(
            MessageDisplay(
              text: _messageController.text.trim(),
              isMe: true,
              mediaUrls: [],
              type: 'TEXT',
              timestamp: DateTime.now().toIso8601String(),
            ),
          );
        });
      }

      if (_selectedImages.isNotEmpty) {
        setState(() {
          _messages.add(
            MessageDisplay(
              text: '',
              isMe: true,
              mediaUrls: _selectedImages.map((f) => f.path).toList(),
              type: 'IMAGE',
              timestamp: DateTime.now().toIso8601String(),
            ),
          );
        });
      }

      // Clear form
      _messageController.clear();
      setState(() => _selectedImages.clear());

      _scrollToBottom();
    } catch (e) {
      print('Error sending message: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi khi gửi tin nhắn: $e')));
    } finally {
      setState(() => _isSending = false);
    }
  }

  // Xử lý typing
  void _onTyping(bool isTyping) {
    if (_stompClient == null) return;

    _stompClient!.send(
      destination: '/app/typing',
      body: jsonEncode({
        'senderId': _currentUserId,
        'receiverId': widget.userId,
        'isTyping': isTyping,
      }),
    );
  }

  // Chọn ảnh
  Future<void> _pickImages() async {
    final List<XFile> images = await _imagePicker.pickMultiImage();

    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images.map((xFile) => File(xFile.path)));
      });
    }
  }

  // Xóa ảnh
  void _removeImage(int index) {
    setState(() => _selectedImages.removeAt(index));
  }

  // Scroll listeners
  void _onScroll() {
    if (_scrollController.position.pixels == 0) {
      _loadMoreMessages();
    }

    final isNearBottom = _isNearBottom();

    if (isNearBottom != !_showScrollDown) {
      setState(() {
        _showScrollDown = !isNearBottom;
        if (isNearBottom) _newMessageCount = 0;
      });
    }
  }

  bool _isNearBottom() {
    if (!_scrollController.hasClients) return true;

    return _scrollController.position.maxScrollExtent -
            _scrollController.position.pixels <
        100;
  }

  void _scrollToBottom({bool animate = true}) {
    if (!_scrollController.hasClients) return;

    if (animate) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  String _formatTimestamp(String? timestamp) {
    if (timestamp == null) return '';

    try {
      final date = DateTime.parse(timestamp);
      final weekdays = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
      final weekday = weekdays[date.weekday % 7];
      final time = DateFormat('HH:mm').format(date);
      final suffix = date.hour >= 12 ? 'CH' : 'SA';

      return '$weekday $time $suffix';
    } catch (e) {
      return '';
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    _stompClient?.deactivate();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1625),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2A1F3D),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.pinkAccent.withOpacity(0.2),
              child: Text(
                widget.userName.isNotEmpty ? widget.userName[0] : '?',
                style: const TextStyle(
                  color: Colors.pinkAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.userName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Messages list
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Colors.pinkAccent,
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount:
                            _messages.length +
                            (_isLoadingMore ? 1 : 0) +
                            (_isPartnerTyping ? 1 : 0),
                        itemBuilder: (context, index) {
                          // Loading indicator ở đầu
                          if (_isLoadingMore && index == 0) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: CircularProgressIndicator(
                                  color: Colors.pinkAccent,
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          }

                          // Điều chỉnh index nếu có loading
                          final messageIndex = _isLoadingMore
                              ? index - 1
                              : index;

                          // Typing indicator
                          if (_isPartnerTyping &&
                              messageIndex == _messages.length) {
                            return _buildTypingIndicator();
                          }

                          final message = _messages[messageIndex];
                          return _MessageBubble(
                            message: message,
                            formatTimestamp: _formatTimestamp,
                          );
                        },
                      ),
              ),

              // Image preview
              if (_selectedImages.isNotEmpty) _buildImagePreview(),

              // Input area
              _buildInputArea(),
            ],
          ),

          // Scroll down button
          if (_showScrollDown)
            Positioned(
              bottom: 80,
              right: 16,
              child: GestureDetector(
                onTap: () {
                  _scrollToBottom();
                  setState(() {
                    _showScrollDown = false;
                    _newMessageCount = 0;
                  });
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: _newMessageCount > 0 ? 16 : 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFa855f7), Color(0xFF7c3aed)],
                    ),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_newMessageCount > 0) ...[
                        Text(
                          'Có $_newMessageCount tin nhắn mới',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      const Icon(
                        Icons.arrow_downward,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade800,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              '${widget.userName.split(' ').last} đang nhập...',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1F3D),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.length,
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: FileImage(_selectedImages[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 12,
                      child: GestureDetector(
                        onTap: () => _removeImage(index),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_selectedImages.length} ảnh đã chọn',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1F3D),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
      ),
      child: Row(
        children: [
          // Nút chọn ảnh
          IconButton(
            onPressed: _isSending ? null : _pickImages,
            icon: const Icon(Icons.image),
            color: Colors.pinkAccent,
          ),

          // Input field
          Expanded(
            child: TextField(
              controller: _messageController,
              enabled: !_isSending,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Aa',
                hintStyle: TextStyle(color: Colors.grey.shade600),
                filled: true,
                fillColor: const Color(0xFF1A1625),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              onChanged: (value) {
                _onTyping(value.isNotEmpty);
              },
              onSubmitted: (_) => _sendMessage(),
            ),
          ),

          // Nút gửi
          IconButton(
            onPressed: _isSending ? null : _sendMessage,
            icon: _isSending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.pinkAccent,
                    ),
                  )
                : const Icon(Icons.send),
            color: Colors.pinkAccent,
          ),
        ],
      ),
    );
  }
}

// ============= MESSAGE BUBBLE WIDGET =============
class _MessageBubble extends StatelessWidget {
  final MessageDisplay message;
  final String Function(String?) formatTimestamp;

  const _MessageBubble({required this.message, required this.formatTimestamp});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: message.isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.type == 'IMAGE' && message.mediaUrls.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: message.text.isNotEmpty ? 8 : 0),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: message.mediaUrls.map((url) {
                  return GestureDetector(
                    onTap: () {
                      // TODO: Mở ảnh fullscreen
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: url.startsWith('/')
                          ? Image.file(
                              File(url),
                              width: message.mediaUrls.length == 1 ? 200 : 100,
                              height: message.mediaUrls.length == 1 ? 200 : 100,
                              fit: BoxFit.cover,
                            )
                          : Image.network(
                              url,
                              width: message.mediaUrls.length == 1 ? 200 : 100,
                              height: message.mediaUrls.length == 1 ? 200 : 100,
                              fit: BoxFit.cover,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) {
                                      return child;
                                    }
                                    return Container(
                                      width: 100,
                                      height: 100,
                                      color: Colors.grey.shade800,
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.pinkAccent,
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    );
                                  },
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.grey.shade800,
                                  child: const Icon(
                                    Icons.error,
                                    color: Colors.red,
                                  ),
                                );
                              },
                            ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
