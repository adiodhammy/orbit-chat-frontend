import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../config/api_config.dart';

class ChatService {
  static IO.Socket? _socket;
  static String? _currentUserId;
  static bool _isConnected = false;
  static final StreamController<Map<String, dynamic>> _messageController = StreamController.broadcast();
  static final StreamController<Map<String, dynamic>> _typingController = StreamController.broadcast();
  static final StreamController<Map<String, dynamic>> _readReceiptController = StreamController.broadcast();
  static final StreamController<Map<String, dynamic>> _reactionController = StreamController.broadcast();

  static void connect(String userId) {
    if (_socket != null && _socket!.connected) return;

    _currentUserId = userId;
    print('🔌 connect to ${ApiConfig.wsUrl}');
    
    _socket = IO.io(ApiConfig.wsUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
      'reconnection': true,
      'reconnectionAttempts': 5,
      'reconnectionDelay': 1000,
      'timeout': 10000,
    });

    _socket!.onConnect((_) {
      _isConnected = true;
      print('✅ Socket.IO connected');
      _socket!.emit('register', userId);
    });

    _socket!.onConnectError((error) {
      print('❌ Connect error: $error');
      _isConnected = false;
    });

    _socket!.onError((error) {
      print('⚠️ Socket.IO error: $error');
    });

    // --- Listen for new messages ---
    _socket!.on('new_message', (data) {
      print('📩 new_message received: $data');
      _messageController.add({'type': 'new_message', 'message': data});
    });

    // --- Listen for typing events ---
    _socket!.on('user_typing', (data) {
      print('⌨️ user_typing received: $data');
      _typingController.add(data);
    });

    // --- Listen for read receipts ---
    _socket!.on('messages_read', (data) {
      print('📖 messages_read received: $data');
      _readReceiptController.add(data);
    });

    // --- Listen for reaction events ---
    _socket!.on('reaction_added', (data) {
      print('➕ reaction_added: $data');
      _reactionController.add({...data, 'type': 'added'});
    });

    _socket!.on('reaction_removed', (data) {
      print('➖ reaction_removed: $data');
      _reactionController.add({...data, 'type': 'removed'});
    });

    _socket!.on('message_sent', (data) {
      print('✅ message_sent: $data');
    });
  }

  static void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _isConnected = false;
  }

  static void sendMessage({
    required String matchId,
    required String senderId,
    String? content,
    String? imageUrl,
    String? audioUrl,
    String? replyToId,
  }) {
    if (_socket == null || !_isConnected) {
      throw Exception('Socket.IO not connected');
    }
    print('📤 Sending message: ${content ?? "[media]"}');
    _socket!.emit('send_message', {
      'matchId': matchId,
      'senderId': senderId,
      'content': content,
      'imageUrl': imageUrl,
      'audioUrl': audioUrl,
      'replyToId': replyToId,
    });
  }

  // --- TYPING INDICATOR ---
  static void sendTypingStart(String matchId, String senderId, String recipientId) {
    if (_socket == null || !_isConnected) return;
    _socket!.emit('typing_start', {
      'matchId': matchId,
      'senderId': senderId,
      'recipientId': recipientId,
    });
  }

  static void sendTypingStop(String matchId, String senderId, String recipientId) {
    if (_socket == null || !_isConnected) return;
    _socket!.emit('typing_stop', {
      'matchId': matchId,
      'senderId': senderId,
      'recipientId': recipientId,
    });
  }

  // --- REACTIONS ---
  static void addReaction(String messageId, String userId, String emoji) {
    if (_socket == null || !_isConnected) return;
    _socket!.emit('add_reaction', {
      'messageId': messageId,
      'userId': userId,
      'emoji': emoji,
    });
  }

  static void removeReaction(String messageId, String userId, String emoji) {
    if (_socket == null || !_isConnected) return;
    _socket!.emit('remove_reaction', {
      'messageId': messageId,
      'userId': userId,
      'emoji': emoji,
    });
  }

  // --- STREAMS ---
  static Stream<Map<String, dynamic>> get messages => _messageController.stream;
  static Stream<Map<String, dynamic>> get typingEvents => _typingController.stream;
  static Stream<Map<String, dynamic>> get readReceipts => _readReceiptController.stream;
  static Stream<Map<String, dynamic>> get reactions => _reactionController.stream;

  static bool get isConnected => _isConnected;
}