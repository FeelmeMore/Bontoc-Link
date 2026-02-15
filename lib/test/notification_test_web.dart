import 'package:flutter/foundation.dart';
import '../data/ChatMessage.dart';
import '../data/session.dart';
import '../repository/NotificationRepository.dart';
import '../helpers/web_debug_helper.dart';

class NotificationTestWeb {
  static final NotificationRepositoryImpl _notificationRepository =
      NotificationRepositoryImpl();

  static Future<void> testNotificationCreation() async {
    if (!kIsWeb) {
      print('❌ This test is only for web deployment');
      return;
    }

    print('🧪 TESTING NOTIFICATION SYSTEM FOR WEB');
    print('─' * 60);

    final currentUser = Session.currentUser;
    if (currentUser == null) {
      print('❌ No current user logged in');
      return;
    }

    final testMessage = ChatMessage(
      id: 'test_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: 'test_conversation_123',
      senderId: 'test_sender_456',
      senderName: 'Test Sender',
      senderRole: 'landlord',
      receiverId: currentUser.id,
      receiverName: currentUser.displayName,
      receiverRole: currentUser.role,
      message:
          'This is a test notification message for web deployment debugging',
      timestamp: DateTime.now(),
    );

    try {
      WebDebugHelper.logWebDeploymentInfo();

      print('🔔 Creating test notification...');
      WebDebugHelper.logChatDebugWeb(
        action: 'Creating test notification',
        conversationId: testMessage.conversationId,
        messageId: testMessage.id,
        data: {
          'recipientId': currentUser.id,
          'senderName': testMessage.senderName,
        },
      );

      final success = await _notificationRepository.createChatNotification(
        recipientId: currentUser.id,
        message: testMessage,
        propertyId: 'test_property_789',
        propertyTitle: 'Test Property for Web Notification',
        propertyImageUrl: 'https://example.com/test-image.jpg',
        type: 'test_message',
      );

      if (success) {
        print('✅ TEST NOTIFICATION CREATED SUCCESSFULLY!');
        WebDebugHelper.logChatDebugWeb(
          action: 'Test notification created successfully',
          conversationId: testMessage.conversationId,
          messageId: testMessage.id,
        );

        await _testNotificationRetrieval(currentUser.id);
      } else {
        print('❌ TEST NOTIFICATION CREATION FAILED');
        WebDebugHelper.logChatDebugWeb(
          action: 'Test notification creation failed',
          error: 'Unknown error during notification creation',
        );
      }
    } catch (e) {
      print('❌ TEST FAILED WITH ERROR: $e');
      WebDebugHelper.logChatDebugWeb(
        action: 'Test notification creation failed',
        error: e.toString(),
      );
    }
  }

  static Future<void> _testNotificationRetrieval(String userId) async {
    print('🔍 Testing notification retrieval...');

    try {
      final streamSubscription = _notificationRepository
          .getUserNotifications(userId)
          .listen((notifications) {
        print('📬 Retrieved ${notifications.length} notifications');

        if (notifications.isNotEmpty) {
          final latestNotification = notifications.first;
          print('🔔 Latest notification:');
          print('   - ID: ${latestNotification.id}');
          print('   - From: ${latestNotification.senderName}');
          print('   - Message: ${latestNotification.messagePreview}');
          print('   - Property: ${latestNotification.propertyTitle ?? 'N/A'}');
          print('   - Type: ${latestNotification.type}');
          print('   - Read: ${latestNotification.isRead}');

          WebDebugHelper.logChatDebugWeb(
            action: 'Retrieved test notification',
            data: {
              'notificationId': latestNotification.id,
              'senderName': latestNotification.senderName,
              'type': latestNotification.type,
            },
          );
        } else {
          print('📭 No notifications found');
          WebDebugHelper.logChatDebugWeb(
            action: 'No notifications retrieved',
            error: 'Stream returned empty list',
          );
        }
      }, onError: (error) {
        print('❌ Stream error: $error');
        WebDebugHelper.logChatDebugWeb(
          action: 'Notification stream error',
          error: error.toString(),
        );
      });

      await Future.delayed(const Duration(seconds: 5));
      await streamSubscription.cancel();

      print('✅ Notification retrieval test completed');
    } catch (e) {
      print('❌ Notification retrieval test failed: $e');
    }
  }

  static void showWebDebuggingInstructions() {
    print('🌐 WEB NOTIFICATION DEBUGGING INSTRUCTIONS');
    print('─' * 60);
    print('1. Open browser Developer Tools (F12)');
    print('2. Go to Console tab');
    print('3. Look for Firebase debug logs with 🔔 emoji');
    print('4. Click Firebase console links to check data');
    print('5. Check Network tab for Firestore API calls');
    print('6. Verify Firebase project configuration');
    print('');
    print(
        '🔗 Firebase Console: https://console.firebase.google.com/project/bontocdb/firestore');
    print(
        '🔗 Notifications Collection: https://console.firebase.google.com/project/bontocdb/firestore/data/ChatNotifications');
    print(
        '🔗 Indexes: https://console.firebase.google.com/project/bontocdb/firestore/indexes');
    print('─' * 60);
  }
}
