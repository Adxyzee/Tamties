import 'package:cloud_firestore/cloud_firestore.dart';

class Community {
  final String id;
  final String name;
  final String description;
  final String iconEmoji;
  final String createdBy;
  final String createdByName;
  final DateTime createdAt;
  final bool isApproved;
  final List<String> memberIds;
  final List<String> adminIds;

  const Community({
    required this.id,
    required this.name,
    required this.description,
    this.iconEmoji = '🌱',
    required this.createdBy,
    required this.createdByName,
    required this.createdAt,
    this.isApproved = false,
    this.memberIds = const [],
    this.adminIds = const [],
  });

  factory Community.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Community(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      iconEmoji: data['iconEmoji'] ?? '🌱',
      createdBy: data['createdBy'] ?? '',
      createdByName: data['createdByName'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      isApproved: data['isApproved'] ?? false,
      memberIds: List<String>.from(data['memberIds'] ?? []),
      adminIds: List<String>.from(data['adminIds'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'iconEmoji': iconEmoji,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'createdAt': Timestamp.fromDate(createdAt),
      'isApproved': isApproved,
      'memberIds': memberIds,
      'adminIds': adminIds,
    };
  }

  Community copyWith({
    String? id,
    String? name,
    String? description,
    String? iconEmoji,
    String? createdBy,
    String? createdByName,
    DateTime? createdAt,
    bool? isApproved,
    List<String>? memberIds,
    List<String>? adminIds,
  }) {
    return Community(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      createdAt: createdAt ?? this.createdAt,
      isApproved: isApproved ?? this.isApproved,
      memberIds: memberIds ?? this.memberIds,
      adminIds: adminIds ?? this.adminIds,
    );
  }
}

class CommunityChannel {
  final String id;
  final String communityId;
  final String name;
  final String description;
  final DateTime createdAt;
  final String? lastMessage;
  final DateTime? lastMessageAt;

  const CommunityChannel({
    required this.id,
    required this.communityId,
    required this.name,
    this.description = '',
    required this.createdAt,
    this.lastMessage,
    this.lastMessageAt,
  });

  factory CommunityChannel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CommunityChannel(
      id: doc.id,
      communityId: data['communityId'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      lastMessage: data['lastMessage'],
      lastMessageAt: data['lastMessageAt'] != null
          ? (data['lastMessageAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'communityId': communityId,
      'name': name,
      'description': description,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastMessage': lastMessage,
      'lastMessageAt':
          lastMessageAt != null ? Timestamp.fromDate(lastMessageAt!) : null,
    };
  }
}

class ChatMessage {
  final String id;
  final String channelId;
  final String communityId;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.channelId,
    required this.communityId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      channelId: data['channelId'] ?? '',
      communityId: data['communityId'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      content: data['content'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'channelId': channelId,
      'communityId': communityId,
      'senderId': senderId,
      'senderName': senderName,
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ChatMessage.fromRTDB(String key, Map<dynamic, dynamic> data) {
    return ChatMessage(
      id: key,
      channelId: data['channelId']?.toString() ?? '',
      communityId: data['communityId']?.toString() ?? '',
      senderId: data['senderId']?.toString() ?? '',
      senderName: data['senderName']?.toString() ?? '',
      content: data['content']?.toString() ?? '',
      createdAt: data['createdAt'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(data['createdAt'] as int)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toRTDB() {
    return {
      'channelId': channelId,
      'communityId': communityId,
      'senderId': senderId,
      'senderName': senderName,
      'content': content,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }
}

class CommunityRequest {
  final String id;
  final String communityName;
  final String communityDescription;
  final String iconEmoji;
  final String requestedBy;
  final String requestedByName;
  final String requestedByEmail;
  final DateTime requestedAt;
  final String status; // 'pending', 'approved', 'rejected'
  final String? adminNote;

  const CommunityRequest({
    required this.id,
    required this.communityName,
    required this.communityDescription,
    this.iconEmoji = '🌱',
    required this.requestedBy,
    required this.requestedByName,
    required this.requestedByEmail,
    required this.requestedAt,
    this.status = 'pending',
    this.adminNote,
  });

  factory CommunityRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CommunityRequest(
      id: doc.id,
      communityName: data['communityName'] ?? '',
      communityDescription: data['communityDescription'] ?? '',
      iconEmoji: data['iconEmoji'] ?? '🌱',
      requestedBy: data['requestedBy'] ?? '',
      requestedByName: data['requestedByName'] ?? '',
      requestedByEmail: data['requestedByEmail'] ?? '',
      requestedAt: (data['requestedAt'] as Timestamp).toDate(),
      status: data['status'] ?? 'pending',
      adminNote: data['adminNote'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'communityName': communityName,
      'communityDescription': communityDescription,
      'iconEmoji': iconEmoji,
      'requestedBy': requestedBy,
      'requestedByName': requestedByName,
      'requestedByEmail': requestedByEmail,
      'requestedAt': Timestamp.fromDate(requestedAt),
      'status': status,
      'adminNote': adminNote,
    };
  }
}
