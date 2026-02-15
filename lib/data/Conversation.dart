import 'package:cloud_firestore/cloud_firestore.dart';

class Conversation {
  final String id;
  final String clientId;
  final String clientName;
  final String landlordId;
  final String landlordName;
  final String? propertyId;
  final String? propertyTitle;
  final String? propertyImageUrl;
  final DateTime lastMessageTime;
  final String lastMessage;
  final String lastMessageSenderId;
  final int unreadCount;
  final bool isActive;
  final Map<String, dynamic> participants;

  Conversation({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.landlordId,
    required this.landlordName,
    this.propertyId,
    this.propertyTitle,
    this.propertyImageUrl,
    required this.lastMessageTime,
    required this.lastMessage,
    required this.lastMessageSenderId,
    this.unreadCount = 0,
    this.isActive = true,
    this.participants = const {},
  });

  factory Conversation.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() ?? {}) as Map<String, dynamic>;
    return Conversation(
      id: doc.id,
      clientId: data['clientId'] ?? '',
      clientName: data['clientName'] ?? '',
      landlordId: data['landlordId'] ?? '',
      landlordName: data['landlordName'] ?? '',
      propertyId: data['propertyId'],
      propertyTitle: data['propertyTitle'],
      propertyImageUrl: data['propertyImageUrl'],
      lastMessageTime:
          (data['lastMessageTime'] is Timestamp) ? (data['lastMessageTime'] as Timestamp).toDate() : (data['lastMessageTime'] is String ? DateTime.tryParse(data['lastMessageTime']) ?? DateTime.now() : DateTime.now()),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageSenderId: data['lastMessageSenderId'] ?? '',
      unreadCount: (data['unreadCount'] is int) ? data['unreadCount'] : (int.tryParse('${data['unreadCount'] ?? 0}') ?? 0),
      isActive: data['isActive'] ?? true,
      participants: Map<String, dynamic>.from(data['participants'] ?? {}),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'clientId': clientId,
      'clientName': clientName,
      'landlordId': landlordId,
      'landlordName': landlordName,
      'propertyId': propertyId,
      'propertyTitle': propertyTitle,
      'propertyImageUrl': propertyImageUrl,
      'lastMessageTime': Timestamp.fromDate(lastMessageTime),
      'lastMessage': lastMessage,
      'lastMessageSenderId': lastMessageSenderId,
      'unreadCount': unreadCount,
      'isActive': isActive,
      'participants': participants,
    };
  }

  String getConversationTitle(String currentUserId) {
    if (currentUserId == clientId) {
      return propertyTitle != null && propertyTitle!.isNotEmpty
          ? '$landlordName - $propertyTitle'
          : landlordName;
    } else {
      return propertyTitle != null && propertyTitle!.isNotEmpty
          ? '$clientName - $propertyTitle'
          : clientName;
    }
  }

  String getOtherParticipantName(String currentUserId) {
    return currentUserId == clientId ? landlordName : clientName;
  }

  String getOtherParticipantId(String currentUserId) {
    return currentUserId == clientId ? landlordId : clientId;
  }

  Conversation copyWith({
    String? id,
    String? clientId,
    String? clientName,
    String? landlordId,
    String? landlordName,
    String? propertyId,
    String? propertyTitle,
    String? propertyImageUrl,
    DateTime? lastMessageTime,
    String? lastMessage,
    String? lastMessageSenderId,
    int? unreadCount,
    bool? isActive,
    Map<String, dynamic>? participants,
  }) {
    return Conversation(
      id: id ?? this.id,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      landlordId: landlordId ?? this.landlordId,
      landlordName: landlordName ?? this.landlordName,
      propertyId: propertyId ?? this.propertyId,
      propertyTitle: propertyTitle ?? this.propertyTitle,
      propertyImageUrl: propertyImageUrl ?? this.propertyImageUrl,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      unreadCount: unreadCount ?? this.unreadCount,
      isActive: isActive ?? this.isActive,
      participants: participants ?? this.participants,
    );
  }
}
