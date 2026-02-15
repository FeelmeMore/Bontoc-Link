import 'package:cloud_firestore/cloud_firestore.dart';

class ChatNotification {
  final String id;
  final String userId; // Recipient user ID
  final String senderId; // Sender user ID
  final String senderName;
  final String senderRole; // 'client' or 'landlord'
  final String conversationId;
  final String messageId;
  final String messagePreview; // First 100 characters of message
  final String? propertyId;
  final String? propertyTitle;
  final String? propertyImageUrl;
  final DateTime timestamp;
  final bool isRead;
  final String
      type; // 'new_message', 'conversation_started', 'property_approved', 'property_denied', 'general'
  final Map<String, dynamic> metadata;

  // Legacy notification support
  final String? title; // For existing notifications
  final String? message; // For existing notifications

  ChatNotification({
    required this.id,
    required this.userId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.conversationId,
    required this.messageId,
    required this.messagePreview,
    this.propertyId,
    this.propertyTitle,
    this.propertyImageUrl,
    required this.timestamp,
    this.isRead = false,
    this.type = 'new_message',
    this.metadata = const {},
    this.title,
    this.message,
  });

  factory ChatNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Handle legacy notification format
    final bool isLegacy = data.containsKey('title') &&
        data.containsKey('message') &&
        !data.containsKey('senderId');

    if (isLegacy) {
      // Legacy notification format
      return ChatNotification(
        id: doc.id,
        userId: data['userId'] ?? '',
        senderId: 'system',
        senderName: 'System',
        senderRole: 'system',
        conversationId: '',
        messageId: '',
        messagePreview: data['message'] ?? '',
        timestamp:
            (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
        isRead: data['isRead'] ?? false,
        type: data['title']?.toString().toLowerCase().contains('approved') ==
                true
            ? 'property_approved'
            : data['title']?.toString().toLowerCase().contains('denied') == true
                ? 'property_denied'
                : 'general',
        metadata: const {},
        title: data['title'],
        message: data['message'],
      );
    }

    // New chat notification format
    return ChatNotification(
      id: doc.id,
      userId: data['userId'] ?? '',
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      senderRole: data['senderRole'] ?? '',
      conversationId: data['conversationId'] ?? '',
      messageId: data['messageId'] ?? '',
      messagePreview: data['messagePreview'] ?? '',
      propertyId: data['propertyId'],
      propertyTitle: data['propertyTitle'],
      propertyImageUrl: data['propertyImageUrl'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] ?? false,
      type: data['type'] ?? 'new_message',
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
      title: data['title'],
      message: data['message'],
    );
  }

  Map<String, dynamic> toFirestore() {
    final Map<String, dynamic> data = {
      'userId': userId,
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
      'type': type,
    };

    // Add chat-specific fields for new notifications
    if (senderId != 'system') {
      data.addAll({
        'senderId': senderId,
        'senderName': senderName,
        'senderRole': senderRole,
        'conversationId': conversationId,
        'messageId': messageId,
        'messagePreview': messagePreview,
        'metadata': metadata,
      });

      // Add property context if available
      if (propertyId != null) data['propertyId'] = propertyId;
      if (propertyTitle != null) data['propertyTitle'] = propertyTitle;
      if (propertyImageUrl != null) data['propertyImageUrl'] = propertyImageUrl;
    }

    // Add legacy fields if they exist
    if (title != null) data['title'] = title;
    if (message != null) data['message'] = message;

    return data;
  }

  ChatNotification copyWith({
    String? id,
    String? userId,
    String? senderId,
    String? senderName,
    String? senderRole,
    String? conversationId,
    String? messageId,
    String? messagePreview,
    String? propertyId,
    String? propertyTitle,
    String? propertyImageUrl,
    DateTime? timestamp,
    bool? isRead,
    String? type,
    Map<String, dynamic>? metadata,
    String? title,
    String? message,
  }) {
    return ChatNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      conversationId: conversationId ?? this.conversationId,
      messageId: messageId ?? this.messageId,
      messagePreview: messagePreview ?? this.messagePreview,
      propertyId: propertyId ?? this.propertyId,
      propertyTitle: propertyTitle ?? this.propertyTitle,
      propertyImageUrl: propertyImageUrl ?? this.propertyImageUrl,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      type: type ?? this.type,
      metadata: metadata ?? this.metadata,
      title: title ?? this.title,
      message: message ?? this.message,
    );
  }

  /// Get notification title based on type and context
  String get notificationTitle {
    // Use legacy title if available
    if (title != null && title!.isNotEmpty) {
      return title!;
    }

    switch (type) {
      case 'conversation_started':
        return propertyTitle != null
            ? 'New conversation about $propertyTitle'
            : 'New conversation started';
      case 'property_approved':
        return 'Property Approved';
      case 'property_denied':
        return 'Property Denied';
      case 'general':
        return 'Notification';
      case 'new_message':
      default:
        return propertyTitle != null
            ? 'New message about $propertyTitle'
            : 'New message from $senderName';
    }
  }

  /// Get notification body text
  String get body {
    // Use legacy message if available
    if (message != null && message!.isNotEmpty) {
      return message!.length > 60
          ? '${message!.substring(0, 60)}...'
          : message!;
    }

    switch (type) {
      case 'conversation_started':
        return '$senderName started a conversation with you';
      case 'property_approved':
        return 'Your property has been approved and is now visible to clients.';
      case 'property_denied':
        return 'Your property submission has been denied. Please review and resubmit.';
      case 'general':
        return messagePreview.isNotEmpty
            ? messagePreview
            : 'You have a new notification';
      case 'new_message':
      default:
        return messagePreview.length > 60
            ? '${messagePreview.substring(0, 60)}...'
            : messagePreview;
    }
  }

  /// Get relative time string (e.g., "2 minutes ago")
  String get relativeTime {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }

  /// Check if this is a legacy notification
  bool get isLegacyNotification => senderId == 'system';

  /// Check if this is a chat notification
  bool get isChatNotification =>
      !isLegacyNotification && conversationId.isNotEmpty;

  /// Get the appropriate icon for this notification
  String get iconType {
    switch (type) {
      case 'property_approved':
      case 'property_denied':
        return 'approval';
      case 'conversation_started':
        return 'chat_start';
      case 'new_message':
        return 'message';
      case 'general':
      default:
        return 'notification';
    }
  }
}
