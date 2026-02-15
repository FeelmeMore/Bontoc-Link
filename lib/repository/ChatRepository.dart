  import 'package:cloud_firestore/cloud_firestore.dart';
  import '../data/ChatMessage.dart';
  import '../data/Conversation.dart';
  import '../helpers/debug_helper.dart';
  import '../helpers/web_debug_helper.dart';
  import '../repository/NotificationRepository.dart';
  import 'package:flutter/foundation.dart';

  abstract class ChatRepository {
    Stream<List<Conversation>> getUserConversations(String userId);

    Stream<List<ChatMessage>> getConversationMessages(String conversationId);

    Future<bool> sendMessage(ChatMessage message);

    Future<String?> createOrGetConversation({
      required String clientId,
      required String clientName,
      required String landlordId,
      required String landlordName,
      String? propertyId,
      String? propertyTitle,
      String? propertyImageUrl,
    });

    Future<bool> markMessagesAsRead(String conversationId, String userId);

    Future<int> getUnreadMessageCount(String userId);

    Future<bool> deleteConversation(String conversationId);

    Future<List<Conversation>> searchConversations(String userId, String query);
  }

  class ChatRepositoryImpl implements ChatRepository {
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;
    final NotificationRepositoryImpl _notificationRepository =
        NotificationRepositoryImpl();

    static const String _conversationsCollection = 'Conversations';
    static const String _messagesCollection = 'Messages';

    @override
    Stream<List<Conversation>> getUserConversations(String userId) {
      if (kIsWeb) {
        WebDebugHelper.logQueryDebugWeb(
          collection: _conversationsCollection,
          query: 'participants.$userId == true, orderBy: lastMessageTime desc',
        );
      } else {
        DebugHelper.logQueryDebug(
          collection: _conversationsCollection,
          query: 'participants.$userId == true, orderBy: lastMessageTime desc',
        );
      }

      return _firestore
          .collection(_conversationsCollection)
          .where('participants.$userId', isEqualTo: true)
          .orderBy('lastMessageTime', descending: true)
          .snapshots()
          .handleError((error) {
        if (kIsWeb) {
          WebDebugHelper.logQueryDebugWeb(
            collection: _conversationsCollection,
            query: 'participants.$userId == true, orderBy: lastMessageTime desc',
            error: error.toString(),
          );
        } else {
          DebugHelper.logQueryDebug(
            collection: _conversationsCollection,
            query: 'participants.$userId == true, orderBy: lastMessageTime desc',
            error: error.toString(),
          );
        }
      }).map((snapshot) {
        if (kIsWeb) {
          WebDebugHelper.logQueryDebugWeb(
            collection: _conversationsCollection,
            query: 'participants.$userId == true, orderBy: lastMessageTime desc',
            resultCount: snapshot.docs.length,
          );
        } else {
          DebugHelper.logQueryDebug(
            collection: _conversationsCollection,
            query: 'participants.$userId == true, orderBy: lastMessageTime desc',
            resultCount: snapshot.docs.length,
          );
        }
        return snapshot.docs
            .map((doc) => Conversation.fromFirestore(doc))
            .toList();
      });
    }

    @override
    Stream<List<ChatMessage>> getConversationMessages(String conversationId) {
      if (kIsWeb) {
        WebDebugHelper.logQueryDebugWeb(
          collection: _messagesCollection,
          query: 'conversationId == $conversationId, orderBy: timestamp asc',
        );
      } else {
        DebugHelper.logQueryDebug(
          collection: _messagesCollection,
          query: 'conversationId == $conversationId, orderBy: timestamp asc',
        );
      }

      return _firestore
          .collection(_messagesCollection)
          .where('conversationId', isEqualTo: conversationId)
          .orderBy('timestamp', descending: false)
          .snapshots()
          .handleError((error) {
        if (kIsWeb) {
          WebDebugHelper.logQueryDebugWeb(
            collection: _messagesCollection,
            query: 'conversationId == $conversationId, orderBy: timestamp asc',
            error: error.toString(),
          );
        } else {
          DebugHelper.logQueryDebug(
            collection: _messagesCollection,
            query: 'conversationId == $conversationId, orderBy: timestamp asc',
            error: error.toString(),
          );
        }
      }).map((snapshot) {
        if (kIsWeb) {
          WebDebugHelper.logQueryDebugWeb(
            collection: _messagesCollection,
            query: 'conversationId == $conversationId, orderBy: timestamp asc',
            resultCount: snapshot.docs.length,
          );
        } else {
          DebugHelper.logQueryDebug(
            collection: _messagesCollection,
            query: 'conversationId == $conversationId, orderBy: timestamp asc',
            resultCount: snapshot.docs.length,
          );
        }
        return snapshot.docs
            .map((doc) => ChatMessage.fromFirestore(doc))
            .toList();
      });
    }

    @override
    Future<bool> sendMessage(ChatMessage message) async {
      final stopwatch = Stopwatch()..start();

      try {
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Sending message',
            conversationId: message.conversationId,
            data: {
              'senderId': message.senderId,
              'receiverId': message.receiverId,
              'message': message.message.substring(
                  0, message.message.length > 50 ? 50 : message.message.length),
            },
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Sending message',
            conversationId: message.conversationId,
            data: {
              'senderId': message.senderId,
              'receiverId': message.receiverId,
              'message': message.message.substring(
                  0, message.message.length > 50 ? 50 : message.message.length),
            },
          );
        }

        final batch = _firestore.batch();

        final messageRef = _firestore.collection(_messagesCollection).doc();
        final messageData = message.copyWith(id: messageRef.id).toFirestore();
        batch.set(messageRef, messageData);

        final conversationRef = _firestore
            .collection(_conversationsCollection)
            .doc(message.conversationId);

        final conversationUpdate = {
          'lastMessage': message.message,
          'lastMessageTime': Timestamp.fromDate(message.timestamp),
          'lastMessageSenderId': message.senderId,
          'unreadCount': FieldValue.increment(1),
        };

        batch.update(conversationRef, conversationUpdate);

        await batch.commit();

        final messageWithId = message.copyWith(id: messageRef.id);
        await _createMessageNotification(messageWithId);

        stopwatch.stop();
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Message sent successfully',
            conversationId: message.conversationId,
            messageId: messageRef.id,
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Message sent successfully',
            conversationId: message.conversationId,
            messageId: messageRef.id,
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        }

        return true;
      } catch (e) {
        stopwatch.stop();
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Failed to send message',
            conversationId: message.conversationId,
            error: e.toString(),
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Failed to send message',
            conversationId: message.conversationId,
            error: e.toString(),
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        }
        print('Error sending message: $e');
        return false;
      }
    }

    @override
    Future<String?> createOrGetConversation({
      required String clientId,
      required String clientName,
      required String landlordId,
      required String landlordName,
      String? propertyId,
      String? propertyTitle,
      String? propertyImageUrl,
    }) async {
      final stopwatch = Stopwatch()..start();

      try {
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Creating/Getting conversation',
            data: {
              'clientId': clientId,
              'landlordId': landlordId,
              'propertyId': propertyId,
            },
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Creating/Getting conversation',
            data: {
              'clientId': clientId,
              'landlordId': landlordId,
              'propertyId': propertyId,
            },
          );
        }

        final conversationQuery = _firestore
            .collection(_conversationsCollection)
            .where('clientId', isEqualTo: clientId)
            .where('landlordId', isEqualTo: landlordId);

        QuerySnapshot existingConversations;

        if (propertyId != null) {
          existingConversations = await conversationQuery
              .where('propertyId', isEqualTo: propertyId)
              .get();
        } else {
          existingConversations =
              await conversationQuery.where('propertyId', isNull: true).get();
        }

        if (existingConversations.docs.isNotEmpty) {
          stopwatch.stop();
          final conversationId = existingConversations.docs.first.id;
          if (kIsWeb) {
            WebDebugHelper.logChatDebugWeb(
              action: 'Found existing conversation',
              conversationId: conversationId,
              data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
            );
          } else {
            DebugHelper.logChatDebug(
              action: 'Found existing conversation',
              conversationId: conversationId,
              data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
            );
          }
          return conversationId;
        }

        final conversationRef =
            _firestore.collection(_conversationsCollection).doc();
        final now = DateTime.now();

        final conversation = Conversation(
          id: conversationRef.id,
          clientId: clientId,
          clientName: clientName,
          landlordId: landlordId,
          landlordName: landlordName,
          propertyId: propertyId,
          propertyTitle: propertyTitle,
          propertyImageUrl: propertyImageUrl,
          lastMessageTime: now,
          lastMessage: 'Conversation started',
          lastMessageSenderId: '',
          unreadCount: 0,
          isActive: true,
          participants: {
            clientId: true,
            landlordId: true,
          },
        );

        await conversationRef.set(conversation.toFirestore());

        await _createConversationNotification(
          conversationId: conversationRef.id,
          clientId: clientId,
          clientName: clientName,
          landlordId: landlordId,
          landlordName: landlordName,
          propertyId: propertyId,
          propertyTitle: propertyTitle,
          propertyImageUrl: propertyImageUrl,
        );

        stopwatch.stop();
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Created new conversation',
            conversationId: conversationRef.id,
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Created new conversation',
            conversationId: conversationRef.id,
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        }

        return conversationRef.id;
      } catch (e) {
        stopwatch.stop();
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Failed to create/get conversation',
            error: e.toString(),
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Failed to create/get conversation',
            error: e.toString(),
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        }
        print('Error creating conversation: $e');
        return null;
      }
    }

    @override
    Future<bool> markMessagesAsRead(String conversationId, String userId) async {
      final stopwatch = Stopwatch()..start();

      try {
        print(
            '🔔 WEB DEBUG: Marking messages as read for conversation: $conversationId, user: $userId');

        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Marking messages as read',
            conversationId: conversationId,
            data: {'userId': userId},
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Marking messages as read',
            conversationId: conversationId,
            data: {'userId': userId},
          );
        }

        final batch = _firestore.batch();

        final unreadMessages = await _firestore
            .collection(_messagesCollection)
            .where('conversationId', isEqualTo: conversationId)
            .where('receiverId', isEqualTo: userId)
            .where('isRead', isEqualTo: false)
            .get();

        if (kIsWeb) {
          WebDebugHelper.logQueryDebugWeb(
            collection: _messagesCollection,
            query:
                'conversationId == $conversationId AND receiverId == $userId AND isRead == false',
            resultCount: unreadMessages.docs.length,
          );
        } else {
          DebugHelper.logQueryDebug(
            collection: _messagesCollection,
            query:
                'conversationId == $conversationId AND receiverId == $userId AND isRead == false',
            resultCount: unreadMessages.docs.length,
          );
        }

        for (final doc in unreadMessages.docs) {
          batch.update(doc.reference, {'isRead': true});
        }

        final conversationRef =
            _firestore.collection(_conversationsCollection).doc(conversationId);
        batch.update(conversationRef, {'unreadCount': 0});

        await batch.commit();

        stopwatch.stop();
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Messages marked as read',
            conversationId: conversationId,
            data: {
              'messagesUpdated': unreadMessages.docs.length,
              'duration': '${stopwatch.elapsedMilliseconds}ms',
            },
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Messages marked as read',
            conversationId: conversationId,
            data: {
              'messagesUpdated': unreadMessages.docs.length,
              'duration': '${stopwatch.elapsedMilliseconds}ms',
            },
          );
        }

        return true;
      } catch (e) {
        stopwatch.stop();
        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Failed to mark messages as read',
            conversationId: conversationId,
            error: e.toString(),
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Failed to mark messages as read',
            conversationId: conversationId,
            error: e.toString(),
            data: {'duration': '${stopwatch.elapsedMilliseconds}ms'},
          );
        }
        print('Error marking messages as read: $e');
        return false;
      }
    }

    @override
    Future<int> getUnreadMessageCount(String userId) async {
      try {
        final unreadMessages = await _firestore
            .collection(_messagesCollection)
            .where('receiverId', isEqualTo: userId)
            .where('isRead', isEqualTo: false)
            .get();

        return unreadMessages.docs.length;
      } catch (e) {
        print('Error getting unread count: $e');
        return 0;
      }
    }

    @override
    Future<bool> deleteConversation(String conversationId) async {
      try {
        final batch = _firestore.batch();

        final messages = await _firestore
            .collection(_messagesCollection)
            .where('conversationId', isEqualTo: conversationId)
            .get();

        for (final doc in messages.docs) {
          batch.delete(doc.reference);
        }

        final conversationRef =
            _firestore.collection(_conversationsCollection).doc(conversationId);
        batch.delete(conversationRef);

        await batch.commit();
        return true;
      } catch (e) {
        print('Error deleting conversation: $e');
        return false;
      }
    }

    @override
    Future<List<Conversation>> searchConversations(
        String userId, String query) async {
      try {
        final conversations = await _firestore
            .collection(_conversationsCollection)
            .where('participants.$userId', isEqualTo: true)
            .get();

        final filteredConversations = conversations.docs
            .map((doc) => Conversation.fromFirestore(doc))
            .where((conversation) {
          final searchTerms = query.toLowerCase();
          return conversation
                  .getOtherParticipantName(userId)
                  .toLowerCase()
                  .contains(searchTerms) ||
              (conversation.propertyTitle?.toLowerCase().contains(searchTerms) ??
                  false) ||
              conversation.lastMessage.toLowerCase().contains(searchTerms);
        }).toList();

        filteredConversations
            .sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));

        return filteredConversations;
      } catch (e) {
        print('Error searching conversations: $e');
        return [];
      }
    }

    Future<void> _createMessageNotification(ChatMessage message) async {
      try {
        final conversationDoc = await _firestore
            .collection(_conversationsCollection)
            .doc(message.conversationId)
            .get();

        if (!conversationDoc.exists) {
          print('❌ Conversation not found for notification');
          return;
        }

        final conversationData = conversationDoc.data() as Map<String, dynamic>;

        await _notificationRepository.createChatNotification(
          recipientId: message.receiverId,
          message: message,
          propertyId: conversationData['propertyId'],
          propertyTitle: conversationData['propertyTitle'],
          propertyImageUrl: conversationData['propertyImageUrl'],
          type: 'new_message',
        );

        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Notification created for message',
            conversationId: message.conversationId,
            messageId: message.id,
            data: {
              'recipientId': message.receiverId,
              'propertyId': conversationData['propertyId'],
            },
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Notification created for message',
            conversationId: message.conversationId,
            messageId: message.id,
            data: {
              'recipientId': message.receiverId,
              'propertyId': conversationData['propertyId'],
            },
          );
        }
      } catch (e) {
        print('❌ Error creating message notification: $e');
      }
    }

    Future<void> _createConversationNotification({
      required String conversationId,
      required String clientId,
      required String clientName,
      required String landlordId,
      required String landlordName,
      String? propertyId,
      String? propertyTitle,
      String? propertyImageUrl,
    }) async {
      try {
        final conversationStartMessage = ChatMessage(
          id: 'conversation_start',
          conversationId: conversationId,
          senderId: clientId,
          senderName: clientName,
          senderRole: 'client',
          receiverId: landlordId,
          receiverName: landlordName,
          receiverRole: 'landlord',
          message: 'Started a conversation with you',
          timestamp: DateTime.now(),
        );

        await _notificationRepository.createChatNotification(
          recipientId: landlordId,
          message: conversationStartMessage,
          propertyId: propertyId,
          propertyTitle: propertyTitle,
          propertyImageUrl: propertyImageUrl,
          type: 'conversation_started',
        );

        if (kIsWeb) {
          WebDebugHelper.logChatDebugWeb(
            action: 'Conversation start notification created',
            conversationId: conversationId,
            data: {
              'recipientId': landlordId,
              'propertyId': propertyId,
            },
          );
        } else {
          DebugHelper.logChatDebug(
            action: 'Conversation start notification created',
            conversationId: conversationId,
            data: {
              'recipientId': landlordId,
              'propertyId': propertyId,
            },
          );
        }
      } catch (e) {
        print('❌ Error creating conversation notification: $e');
      }
    }
  }
