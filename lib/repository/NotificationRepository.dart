import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/ChatNotification.dart';
import '../data/ChatMessage.dart';
import '../helpers/debug_helper.dart';
import '../helpers/web_debug_helper.dart';
import 'package:flutter/foundation.dart';


abstract class NotificationRepository {
  /// Get notifications for a user (real-time stream)
  Stream<List<ChatNotification>> getUserNotifications(String userId);

  /// Create a chat notification
  Future<bool> createChatNotification({
    required String recipientId,
    required ChatMessage message,
    String? propertyId,
    String? propertyTitle,
    String? propertyImageUrl,
    String type = 'new_message',
  });

  /// Mark notification as read
  Future<bool> markNotificationAsRead(String notificationId);

  /// Mark all notifications as read for a user
  Future<bool> markAllNotificationsAsRead(String userId);

  /// Get unread notification count
  Future<int> getUnreadNotificationCount(String userId);

  /// Delete notification
  Future<bool> deleteNotification(String notificationId);

  /// Clear all notifications for a user
  Future<bool> clearAllNotifications(String userId);

  /// Get notifications by conversation
  Stream<List<ChatNotification>> getConversationNotifications(
      String conversationId);
}

class NotificationRepositoryImpl implements NotificationRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _notificationsCollection = 'ChatNotifications';

  @override
Stream<List<ChatNotification>> getUserNotifications(String userId) {
  print('🔔 DEBUG: Getting notifications for user: $userId');

  if (kIsWeb) {
    WebDebugHelper.logQueryDebugWeb(
      collection: _notificationsCollection,
      query: 'userId == $userId, orderBy: timestamp desc',
    );
  } else {
    DebugHelper.logQueryDebug(
      collection: _notificationsCollection,
      query: 'userId == $userId, orderBy: timestamp desc',
    );
  }

  // Chat notifications stream
  final chatNotificationsStream = _firestore
      .collection(_notificationsCollection)
      .where('userId', isEqualTo: userId)
      .orderBy('timestamp', descending: true)
      .limit(25)
      .snapshots();

  // Legacy notifications stream (only "Property Saved")
  final legacyNotificationsStream = _firestore
      .collection('Notifications')
      .where('userId', isEqualTo: userId)
      .where('title', isEqualTo: 'Property Saved') // ✅ Only property saved
      .orderBy('timestamp', descending: true)
      .limit(25)
      .snapshots();

  return chatNotificationsStream.asyncMap<List<ChatNotification>>((chatSnapshot) async {
    try {
      final legacySnapshot = await legacyNotificationsStream.first;

      final chatNotifications = chatSnapshot.docs.map((doc) {
        return ChatNotification.fromFirestore(doc);
      }).toList();

      final legacyNotifications = legacySnapshot.docs.map((doc) {
        final data = doc.data();
        return ChatNotification(
          id: doc.id,
          userId: data['userId'] ?? '',
          senderId: 'system',
          senderName: 'Admin',
          senderRole: 'admin',
          conversationId: '',
          messageId: '',
          messagePreview: data['message'] ?? '',
          timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
          isRead: data['isRead'] ?? false,
          type: 'property_saved', 
          metadata: const {},
          title: data['title'],
          message: data['message'],
        );
      }).toList();

      final allNotifications = [...chatNotifications, ...legacyNotifications];
      allNotifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return allNotifications.take(50).toList();
    } catch (e) {
      print('❌ NOTIFICATION STREAM ERROR: $e');
      return [];
    }
  }).handleError((error) {
    print('❌ NOTIFICATION STREAM ERROR: $error');
    return <ChatNotification>[];
  });
}


  @override
  Future<bool> createChatNotification({
    required String recipientId,
    required ChatMessage message,
    String? propertyId,
    String? propertyTitle,
    String? propertyImageUrl,
    String type = 'new_message',
  }) async {
    final stopwatch = Stopwatch()..start();

    try {
      if (recipientId == message.senderId) {
        print(
            '🔔 DEBUG: Skipping notification - sender and recipient are the same');
        return true;
      }

      print('🔔 DEBUG: Creating notification for recipient: $recipientId');
      print(
          '🔔 DEBUG: Message from: ${message.senderName} (${message.senderRole})');
      print('🔔 DEBUG: Property context: $propertyTitle');

      final notification = ChatNotification(
        id: '', 
        userId: recipientId,
        senderId: message.senderId,
        senderName: message.senderName,
        senderRole: message.senderRole,
        conversationId: message.conversationId,
        messageId: message.id,
        messagePreview: _truncateMessage(message.message, 100),
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        propertyImageUrl: propertyImageUrl,
        timestamp: message.timestamp,
        type: type,
        metadata: {
          'receiverId': message.receiverId,
          'receiverName': message.receiverName,
          'receiverRole': message.receiverRole,
        },
      );

      final recentNotifications = await _firestore
          .collection(_notificationsCollection)
          .where('userId', isEqualTo: recipientId)
          .where('conversationId', isEqualTo: message.conversationId)
          .where('timestamp',
              isGreaterThan: Timestamp.fromDate(
                  DateTime.now().subtract(const Duration(minutes: 1))))
          .get();

      if (recentNotifications.docs.isNotEmpty) {
        print(
            '🔔 DEBUG: Skipping duplicate notification - recent notification exists');
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Skipped duplicate notification',
            conversationId: message.conversationId,
            data: {
              'recipientId': recipientId,
              'reason': 'Recent notification exists'
            },
          );
        }
        return true;
      }

      print('🔔 DEBUG: Creating notification document in Firestore...');

      final docRef = await _firestore
          .collection(_notificationsCollection)
          .add(notification.toFirestore());

      stopwatch.stop();

      print('✅ NOTIFICATION CREATED SUCCESSFULLY!');
      print('🔔 Notification ID: ${docRef.id}');
      print('🔔 Recipient: $recipientId');
      print('🔔 Duration: ${stopwatch.elapsedMilliseconds}ms');

      if (kIsWeb) {
        WebDebugHelper.logChatDebugWeb(
          action: 'Chat notification created',
          conversationId: message.conversationId,
          messageId: message.id,
          data: {
            'notificationId': docRef.id,
            'recipientId': recipientId,
            'duration': '${stopwatch.elapsedMilliseconds}ms',
          },
        );
      } else {
        DebugHelper.logChatDebug(
          action: 'Chat notification created',
          conversationId: message.conversationId,
          messageId: message.id,
          data: {
            'notificationId': docRef.id,
            'recipientId': recipientId,
            'duration': '${stopwatch.elapsedMilliseconds}ms',
          },
        );
      }

      return true;
    } catch (e) {
      stopwatch.stop();

      print('❌ NOTIFICATION CREATION FAILED!');
      print('❌ Error: $e');
      print('❌ Duration: ${stopwatch.elapsedMilliseconds}ms');

      if (kIsWeb) {
        WebDebugHelper.logChatDebugWeb(
          action: 'Failed to create chat notification',
          conversationId: message.conversationId,
          error: e.toString(),
          data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
        );
      } else {
        DebugHelper.logChatDebug(
          action: 'Failed to create chat notification',
          conversationId: message.conversationId,
          error: e.toString(),
          data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
        );
      }
      print('Error creating chat notification: $e');
      return false;
    }
  }

  @override
  Future<bool> markNotificationAsRead(String notificationId) async {
    try {
      final chatNotificationDoc = await _firestore
          .collection(_notificationsCollection)
          .doc(notificationId)
          .get();

      if (chatNotificationDoc.exists) {
        await chatNotificationDoc.reference.update({'isRead': true});
        print('💬 Chat notification marked as read: $notificationId');
        return true;
      }

      final legacyNotificationDoc = await _firestore
          .collection('Notifications')
          .doc(notificationId)
          .get();

      if (legacyNotificationDoc.exists) {
        await legacyNotificationDoc.reference.update({'isRead': true});
        print('💬 Legacy notification marked as read: $notificationId');
        return true;
      }

      print('❌ Notification not found in any collection: $notificationId');
      return false;
    } catch (e) {
      print('❌ Error marking notification as read: $e');
      return false;
    }
  }

  @override
  Future<bool> markAllNotificationsAsRead(String userId) async {
    try {
      final batch = _firestore.batch();

      final unreadChatNotifications = await _firestore
          .collection(_notificationsCollection)
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in unreadChatNotifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      final unreadLegacyNotifications = await _firestore
          .collection('Notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in unreadLegacyNotifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();

      print(
          '💬 All notifications marked as read for user: $userId (${unreadChatNotifications.docs.length} chat + ${unreadLegacyNotifications.docs.length} legacy)');
      return true;
    } catch (e) {
      print('❌ Error marking all notifications as read: $e');
      return false;
    }
  }

  @override
  Future<int> getUnreadNotificationCount(String userId) async {
    try {
      final unreadChatNotifications = await _firestore
          .collection(_notificationsCollection)
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final unreadLegacyNotifications = await _firestore
          .collection('Notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final totalUnread = unreadChatNotifications.docs.length +
          unreadLegacyNotifications.docs.length;
      print(
          '🔔 Unread count for user $userId: $totalUnread (${unreadChatNotifications.docs.length} chat + ${unreadLegacyNotifications.docs.length} legacy)');

      return totalUnread;
    } catch (e) {
      print('❌ Error getting unread notification count: $e');
      return 0;
    }
  }

  @override
  Future<bool> deleteNotification(String notificationId) async {
    try {
      final chatNotificationDoc = await _firestore
          .collection(_notificationsCollection)
          .doc(notificationId)
          .get();

      if (chatNotificationDoc.exists) {
        await chatNotificationDoc.reference.delete();
        print('💬 Chat notification deleted: $notificationId');
        return true;
      }

      final legacyNotificationDoc = await _firestore
          .collection('Notifications')
          .doc(notificationId)
          .get();

      if (legacyNotificationDoc.exists) {
        await legacyNotificationDoc.reference.delete();
        print('💬 Legacy notification deleted: $notificationId');
        return true;
      }

      print('❌ Notification not found in any collection: $notificationId');
      return false;
    } catch (e) {
      print('❌ Error deleting notification: $e');
      return false;
    }
  }

  @override
  Future<bool> clearAllNotifications(String userId) async {
    try {
      final batch = _firestore.batch();

      final chatNotifications = await _firestore
          .collection(_notificationsCollection)
          .where('userId', isEqualTo: userId)
          .get();

      for (final doc in chatNotifications.docs) {
        batch.delete(doc.reference);
      }

      final legacyNotifications = await _firestore
          .collection('Notifications')
          .where('userId', isEqualTo: userId)
          .get();

      for (final doc in legacyNotifications.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      print(
          '💬 All notifications cleared for user: $userId (${chatNotifications.docs.length} chat + ${legacyNotifications.docs.length} legacy)');
      return true;
    } catch (e) {
      print('❌ Error clearing all notifications: $e');
      return false;
    }
  }

  @override
  Stream<List<ChatNotification>> getConversationNotifications(
      String conversationId) {
    return _firestore
        .collection(_notificationsCollection)
        .where('conversationId', isEqualTo: conversationId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatNotification.fromFirestore(doc))
            .toList());
  }

  String _truncateMessage(String message, int maxLength) {
    if (message.length <= maxLength) {
      return message;
    }
    return '${message.substring(0, maxLength)}...';
  }
}
