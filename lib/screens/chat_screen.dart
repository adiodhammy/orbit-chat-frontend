import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config/api_config.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';

class ChatScreen extends StatefulWidget {
  final String matchId;
  final String userId;
  final String userName;

  const ChatScreen({
    super.key,
    required this.matchId,
    required this.userId,
    required this.userName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isLoading = true;
  bool _isConnected = false;
  bool _isOtherTyping = false;
  bool _isUploadingImage = false;
  bool _isRecording = false;
  bool _isUploadingAudio = false;
  String? _currentUserId;
  String? _replyToId;
  String? _replyToContent;
  String? _recordingPath;
  AudioRecorder _recorder = AudioRecorder();
  Timer? _recordingTimer;
  int _recordingDuration = 0;

  static const List<String> _reactionEmojis = ['❤️', '😂', '😮', '😢', '👍'];

  @override
  void initState() {
    super.initState();
    _fetchMessages();
    _connectWebSocket();
  }

  @override
  void dispose() {
    ChatService.disconnect();
    _messageController.dispose();
    _audioPlayer.dispose();
    _recordingTimer?.cancel();
    _recorder.stop();
    super.dispose();
  }

  void _connectWebSocket() async {
    final userId = await AuthService.getUserId();
    if (userId == null) return;

    _currentUserId = userId;
    ChatService.connect(userId);

    ChatService.reactions.listen((data) {
      final messageId = data['messageId'];
      final emoji = data['emoji'];
      final userId = data['userId'];
      final type = data['type'];

      setState(() {
        for (var msg in _messages) {
          if (msg['id'] == messageId) {
            Map<String, int> reactions = Map.from(msg['reactions'] ?? {});
            if (type == 'added') {
              reactions[emoji] = (reactions[emoji] ?? 0) + 1;
            } else if (type == 'removed') {
              if (reactions[emoji] != null && reactions[emoji]! > 1) {
                reactions[emoji] = reactions[emoji]! - 1;
              } else {
                reactions.remove(emoji);
              }
            }
            msg['reactions'] = reactions;
            break;
          }
        }
      });
    });

    ChatService.messages.listen((data) {
      try {
        if (data['type'] == 'new_message') {
          final message = data['message'];
          if (message['matchId'] == widget.matchId) {
            final content = message['content'] ?? '';
            final imageUrl = message['imageUrl'];
            final audioUrl = message['audioUrl'];
            if (mounted) {
              setState(() {
                _messages.add({
                  'id': message['id'] ?? '',
                  'senderId': message['senderId'] ?? '',
                  'content': content,
                  'imageUrl': imageUrl,
                  'audioUrl': audioUrl,
                  'sentAt': message['sentAt'] ?? DateTime.now().toIso8601String(),
                  'isRead': message['isRead'] ?? false,
                  'replyToId': message['replyToId'],
                  'replyToContent': message['replyTo']?['content'] ?? '',
                  'reactions': {},
                });
              });
              if (message['senderId'] != _currentUserId) {
                AuthService.markMessagesAsRead(widget.matchId);
                NotificationService().showMessageNotification(
                  'New message from ${widget.userName}',
                  content.isNotEmpty ? content : '[Image]',
                  onTap: () {},
                );
              }
            }
          }
        }
      } catch (e) {
        print('Error handling new message: $e');
      }
    }, onError: (error) {
      print('WebSocket error: $error');
    });

    ChatService.typingEvents.listen((data) {
      if (data['matchId'] == widget.matchId) {
        setState(() {
          _isOtherTyping = data['isTyping'] == true;
        });
      }
    }, onError: (error) {
      print('Typing stream error: $error');
    });

    ChatService.readReceipts.listen((data) {
      if (data['matchId'] == widget.matchId) {
        setState(() {
          for (var msg in _messages) {
            if (msg['senderId'] != _currentUserId) {
              msg['isRead'] = true;
            }
          }
        });
      }
    }, onError: (error) {
      print('Read receipt stream error: $error');
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() => _isConnected = ChatService.isConnected);
      }
    });
  }

  Future<void> _fetchMessages() async {
    final token = await AuthService.getToken();
    if (token == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/messages/${widget.matchId}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _messages.addAll(
              (data['messages'] as List).map((msg) => {
                'id': msg['id'] ?? '',
                'senderId': msg['senderId'] ?? '',
                'content': msg['content'] ?? '',
                'imageUrl': msg['imageUrl'],
                'audioUrl': msg['audioUrl'],
                'sentAt': msg['sentAt'] ?? DateTime.now().toIso8601String(),
                'isRead': msg['isRead'] ?? false,
                'replyToId': msg['replyToId'],
                'replyToContent': msg['replyTo']?['content'] ?? '',
                'reactions': msg['reactions'] ?? {},
              }).toList()
            );
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Error fetching messages: $e');
      if (mounted) setState(() => _isLoading = false);
    }

    _currentUserId = await AuthService.getUserId();
    if (_currentUserId != null) {
      AuthService.markMessagesAsRead(widget.matchId);
    }
  }

  Future<void> _sendMessage({
    String? content,
    String? imageUrl,
    String? audioUrl,
  }) async {
    final senderId = await AuthService.getUserId();
    if (senderId == null) return;

    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';

    if (mounted) {
      setState(() {
        _messages.add({
          'id': tempId,
          'senderId': senderId,
          'content': content,
          'imageUrl': imageUrl,
          'audioUrl': audioUrl,
          'sentAt': DateTime.now().toIso8601String(),
          'isRead': false,
          'replyToId': _replyToId,
          'replyToContent': _replyToContent ?? '',
          'reactions': {},
        });
        _messageController.clear();
        if (_currentUserId != null) {
          ChatService.sendTypingStop(widget.matchId, _currentUserId!, widget.userId);
        }
        _replyToId = null;
        _replyToContent = null;
      });
    }

    try {
      if (ChatService.isConnected) {
        ChatService.sendMessage(
          matchId: widget.matchId,
          senderId: senderId,
          content: content,
          imageUrl: imageUrl,
          audioUrl: audioUrl,
          replyToId: _replyToId,
        );
      } else {
        final token = await AuthService.getToken();
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/messages'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'matchId': widget.matchId,
            'content': content,
            'imageUrl': imageUrl,
            'audioUrl': audioUrl,
            'replyToId': _replyToId,
          }),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.removeWhere((m) => m['id'] == tempId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send message')),
        );
      }
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;

    setState(() => _isUploadingImage = true);

    final file = File(pickedFile.path);
    final imageUrl = await AuthService.uploadChatImage(file);

    setState(() => _isUploadingImage = false);

    if (imageUrl != null) {
      await _sendMessage(imageUrl: imageUrl);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to upload image')),
        );
      }
    }
  }

  Future<void> _startRecording() async {
    try {
      if (await _recorder.hasPermission()) {
        setState(() {
          _isRecording = true;
          _recordingDuration = 0;
        });
        _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          setState(() {
            _recordingDuration++;
          });
        });

        final recordPath = '${Directory.systemTemp.path}/voice_note_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _recorder.start(
          const RecordConfig(),
          path: recordPath,
        );

        setState(() {
          _recordingPath = recordPath;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission denied')),
        );
      }
    } catch (e) {
      print('Error starting recording: $e');
    }
  }

  Future<void> _stopRecording({bool send = true}) async {
    if (!_isRecording) return;

    _recordingTimer?.cancel();
    final path = await _recorder.stop();

    setState(() {
      _isRecording = false;
      _isUploadingAudio = true;
    });

    if (send && path != null) {
      final file = File(path);
      final audioUrl = await AuthService.uploadChatAudio(file);
      setState(() => _isUploadingAudio = false);
      if (audioUrl != null) {
        await _sendMessage(audioUrl: audioUrl);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to upload audio')),
          );
        }
      }
    } else {
      setState(() => _isUploadingAudio = false);
      if (path != null) {
        File(path).delete();
      }
    }

    setState(() {
      _recordingPath = null;
      _recordingDuration = 0;
    });
  }

  void _handleReaction(String messageId, String emoji) async {
    final userId = await AuthService.getUserId();
    if (userId == null) return;

    final key = '${messageId}_$emoji';
    if (_userReactions.contains(key)) {
      ChatService.removeReaction(messageId, userId, emoji);
      setState(() {
        _userReactions.remove(key);
        for (var msg in _messages) {
          if (msg['id'] == messageId) {
            Map<String, int> reactions = Map.from(msg['reactions'] ?? {});
            if (reactions.containsKey(emoji)) {
              if (reactions[emoji]! > 1) {
                reactions[emoji] = reactions[emoji]! - 1;
              } else {
                reactions.remove(emoji);
              }
              msg['reactions'] = reactions;
            }
            break;
          }
        }
      });
    } else {
      ChatService.addReaction(messageId, userId, emoji);
      setState(() {
        _userReactions.add(key);
        for (var msg in _messages) {
          if (msg['id'] == messageId) {
            Map<String, int> reactions = Map.from(msg['reactions'] ?? {});
            reactions[emoji] = (reactions[emoji] ?? 0) + 1;
            msg['reactions'] = reactions;
            break;
          }
        }
      });
    }
  }

  final Set<String> _userReactions = {};

  @override
  Widget build(BuildContext context) {
    final currentUserId = widget.userId;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Chat with ${widget.userName}'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(
              _isConnected ? Icons.wifi : Icons.wifi_off,
              color: _isConnected ? Colors.green : Colors.red,
            ),
            onPressed: () {},
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_isOtherTyping)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      '${widget.userName} is typing...',
                      style: TextStyle(
                        color: theme.primaryColor,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                Expanded(
                  child: _messages.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
                              SizedBox(height: 16),
                              Text(
                                'No messages yet',
                                style: TextStyle(fontSize: 18, color: Colors.grey),
                              ),
                              Text(
                                'Say hello to start the conversation! 👋',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _messages.length,
                          reverse: true,
                          itemBuilder: (context, index) {
                            final reversedIndex = _messages.length - 1 - index;
                            final message = _messages[reversedIndex];
                            final isMe = message['senderId'] == currentUserId;
                            final content = message['content'] ?? '';
                            final imageUrl = message['imageUrl'];
                            final audioUrl = message['audioUrl'];
                            final isRead = message['isRead'] ?? false;
                            final replyToId = message['replyToId'];
                            final replyToContent = message['replyToContent'] ?? '';
                            final reactions = Map<String, int>.from(message['reactions'] ?? {});

                            return GestureDetector(
                              onLongPress: () {
                                showModalBottomSheet(
                                  context: context,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                                  ),
                                  builder: (context) => Container(
                                    padding: const EdgeInsets.all(16),
                                    height: 150,
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                          children: _reactionEmojis.map((emoji) {
                                            return GestureDetector(
                                              onTap: () {
                                                Navigator.pop(context);
                                                _handleReaction(message['id'], emoji);
                                              },
                                              child: Text(emoji, style: const TextStyle(fontSize: 36)),
                                            );
                                          }).toList(),
                                        ),
                                        const Divider(),
                                        ListTile(
                                          leading: const Icon(Icons.reply),
                                          title: const Text('Reply'),
                                          onTap: () {
                                            Navigator.pop(context);
                                            setState(() {
                                              _replyToId = message['id'];
                                              _replyToContent = content.isNotEmpty ? content : '[Media]';
                                            });
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text('Replying to: ${content.isNotEmpty ? content : '[Media]'}'),
                                                duration: const Duration(seconds: 2),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              child: Align(
                                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  constraints: BoxConstraints(
                                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMe ? Colors.deepPurple : Colors.grey[300],
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (replyToId != null && replyToContent.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          margin: const EdgeInsets.only(bottom: 6),
                                          decoration: BoxDecoration(
                                            color: isMe ? Colors.deepPurple.shade300 : Colors.grey.shade400,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            replyToContent,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isMe ? Colors.white70 : Colors.black54,
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ),
                                      if (imageUrl != null)
                                        GestureDetector(
                                          onTap: () {
                                            showDialog(
                                              context: context,
                                              builder: (_) => Dialog(
                                                child: InteractiveViewer(
                                                  child: CachedNetworkImage(
                                                    imageUrl: imageUrl,
                                                    fit: BoxFit.contain,
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: CachedNetworkImage(
                                              imageUrl: imageUrl,
                                              width: 200,
                                              height: 200,
                                              fit: BoxFit.cover,
                                              placeholder: (context, url) => Container(
                                                width: 200,
                                                height: 200,
                                                color: Colors.grey[300],
                                                child: const Center(
                                                  child: CircularProgressIndicator(),
                                                ),
                                              ),
                                              errorWidget: (context, url, error) => Container(
                                                width: 200,
                                                height: 200,
                                                color: Colors.grey[300],
                                                child: const Icon(Icons.broken_image, color: Colors.grey),
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (audioUrl != null)
                                        Padding(
                                          padding: EdgeInsets.only(top: imageUrl != null ? 8 : 0),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: Icon(
                                                  _audioPlayer.state == PlayerState.playing
                                                      ? Icons.pause
                                                      : Icons.play_arrow,
                                                ),
                                                onPressed: () async {
                                                  if (_audioPlayer.state == PlayerState.playing) {
                                                    await _audioPlayer.pause();
                                                  } else {
                                                    await _audioPlayer.play(UrlSource(audioUrl));
                                                  }
                                                },
                                              ),
                                              const Text('Voice note'),
                                            ],
                                          ),
                                        ),
                                      if (content.isNotEmpty && imageUrl == null && audioUrl == null)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 4),
                                          child: Text(
                                            content,
                                            style: TextStyle(
                                              color: isMe ? Colors.white : Colors.black87,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      if (reactions.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Wrap(
                                            spacing: 4,
                                            children: reactions.entries.map((entry) {
                                              return GestureDetector(
                                                onTap: () {
                                                  _handleReaction(message['id'], entry.key);
                                                },
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: isMe ? Colors.deepPurple.shade200 : Colors.grey[200],
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Text(
                                                    '${entry.key} ${entry.value}',
                                                    style: const TextStyle(fontSize: 12),
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      if (isMe) ...[
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              isRead ? 'Read' : 'Sent',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: isMe ? Colors.white70 : Colors.grey[600],
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              isRead ? Icons.done_all : Icons.done,
                                              size: 12,
                                              color: isMe ? Colors.white70 : Colors.grey[600],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (_isUploadingImage)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: const Row(
                      children: [
                        CircularProgressIndicator(strokeWidth: 2),
                        SizedBox(width: 12),
                        Text('Uploading image...'),
                      ],
                    ),
                  ),
                if (_isUploadingAudio)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: const Row(
                      children: [
                        CircularProgressIndicator(strokeWidth: 2),
                        SizedBox(width: 12),
                        Text('Uploading voice note...'),
                      ],
                    ),
                  ),
                if (_isRecording)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, color: Colors.red),
                        const SizedBox(width: 8),
                        Text(
                          'Recording: ${_recordingDuration}s',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                if (_replyToId != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withOpacity(0.1),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Replying to: $_replyToContent',
                            style: TextStyle(
                              color: theme.primaryColor,
                              fontStyle: FontStyle.italic,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            setState(() {
                              _replyToId = null;
                              _replyToContent = null;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.image, color: Colors.deepPurple),
                        onPressed: _pickImage,
                      ),
                      GestureDetector(
                        onLongPressStart: (_) => _startRecording(),
                        onLongPressEnd: (_) => _stopRecording(send: true),
                        child: Icon(
                          _isRecording ? Icons.stop : Icons.mic,
                          color: _isRecording ? Colors.red : Colors.deepPurple,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: const InputDecoration(
                            hintText: 'Type a message...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(12)),
                            ),
                          ),
                          onChanged: (text) {
                            if (_currentUserId == null) return;
                            if (text.isNotEmpty) {
                              ChatService.sendTypingStart(
                                widget.matchId,
                                _currentUserId!,
                                widget.userId,
                              );
                            } else {
                              ChatService.sendTypingStop(
                                widget.matchId,
                                _currentUserId!,
                                widget.userId,
                              );
                            }
                          },
                          onSubmitted: (_) => _sendMessage(content: _messageController.text.trim()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => _sendMessage(content: _messageController.text.trim()),
                        icon: const Icon(Icons.send, color: Colors.deepPurple),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}