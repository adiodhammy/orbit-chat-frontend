class Message {
  final String id;
  final String senderId;
  final String? content;
  final String? imageUrl;
  final String? audioUrl;  // <-- NEW
  final DateTime sentAt;
  final bool isRead;
  final String? replyToId;
  final Message? replyToMessage;
  final Map<String, int> reactions;

  Message({
    required this.id,
    required this.senderId,
    this.content,
    this.imageUrl,
    this.audioUrl,  // <-- NEW
    required this.sentAt,
    this.isRead = false,
    this.replyToId,
    this.replyToMessage,
    this.reactions = const {},
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] ?? '',
      senderId: json['senderId'] ?? '',
      content: json['content'],
      imageUrl: json['imageUrl'],
      audioUrl: json['audioUrl'],  // <-- NEW
      sentAt: json['sentAt'] != null
          ? DateTime.parse(json['sentAt'])
          : DateTime.now(),
      isRead: json['isRead'] ?? false,
      replyToId: json['replyToId'],
      replyToMessage: json['replyTo'] != null
          ? Message.fromJson(json['replyTo'])
          : null,
      reactions: Map<String, int>.from(json['reactions'] ?? {}),
    );
  }
}