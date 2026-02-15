import 'package:flutter/material.dart';
import '../repository/ChatRepository.dart';
import '../data/session.dart';
import '../data/Property.dart';
import '../pages/ChatScreen.dart';
import '../data/Conversation.dart';

class ChatHelper {
  static final ChatRepositoryImpl _chatRepository = ChatRepositoryImpl();

  /// Start a chat with a landlord about a specific property
  static Future<void> startChatWithLandlord({
    required BuildContext context,
    required Property property,
  }) async {
    final currentUser = Session.currentUser;

    if (currentUser == null) {
      _showError(context, 'Please login to start a conversation');
      return;
    }

    if (currentUser.role != 'client') {
      _showError(
          context, 'Only clients can start conversations with landlords');
      return;
    }

    if (currentUser.id == property.ownerId) {
      _showError(context, 'You cannot chat with yourself');
      return;
    }

    try {
      // Show loading
      _showLoading(context);

      // Get landlord info from property
      final landlordId = property.ownerId;
      final landlordName = property.ownerEmail
          .split('@')[0]; // Use email prefix as name fallback

      // Create or get conversation
      final conversationId = await _chatRepository.createOrGetConversation(
        clientId: currentUser.id,
        clientName: currentUser.displayName,
        landlordId: landlordId,
        landlordName: landlordName,
        propertyId: property.id,
        propertyTitle: property.title,
        propertyImageUrl:
            property.imageUrl.isNotEmpty ? property.imageUrl : null,
      );

      // Hide loading
      Navigator.pop(context);

      if (conversationId != null) {
        // Create conversation object for navigation
        final conversation = Conversation(
          id: conversationId,
          clientId: currentUser.id,
          clientName: currentUser.displayName,
          landlordId: landlordId,
          landlordName: landlordName,
          propertyId: property.id,
          propertyTitle: property.title,
          propertyImageUrl:
              property.imageUrl.isNotEmpty ? property.imageUrl : null,
          lastMessageTime: DateTime.now(),
          lastMessage: 'Conversation started',
          lastMessageSenderId: '',
        );

        // Navigate to chat screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              conversationId: conversationId,
              conversation: conversation,
            ),
          ),
        );
      } else {
        _showError(context, 'Failed to start conversation. Please try again.');
      }
    } catch (e) {
      // Hide loading if it's showing
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      _showError(context, 'An error occurred: ${e.toString()}');
    }
  }

  /// Start a general chat (without property context)
  static Future<void> startGeneralChat({
    required BuildContext context,
    required String otherUserId,
    required String otherUserName,
    required String otherUserRole,
  }) async {
    final currentUser = Session.currentUser;

    if (currentUser == null) {
      _showError(context, 'Please login to start a conversation');
      return;
    }

    if (currentUser.id == otherUserId) {
      _showError(context, 'You cannot chat with yourself');
      return;
    }

    try {
      _showLoading(context);

      String? conversationId;

      if (currentUser.role == 'client' && otherUserRole == 'landlord') {
        conversationId = await _chatRepository.createOrGetConversation(
          clientId: currentUser.id,
          clientName: currentUser.displayName,
          landlordId: otherUserId,
          landlordName: otherUserName,
        );
      } else if (currentUser.role == 'landlord' && otherUserRole == 'client') {
        conversationId = await _chatRepository.createOrGetConversation(
          clientId: otherUserId,
          clientName: otherUserName,
          landlordId: currentUser.id,
          landlordName: currentUser.displayName,
        );
      } else {
        Navigator.pop(context);
        _showError(
            context, 'Chat is only available between clients and landlords');
        return;
      }

      Navigator.pop(context);

      if (conversationId != null) {
        final conversation = Conversation(
          id: conversationId,
          clientId: currentUser.role == 'client' ? currentUser.id : otherUserId,
          clientName: currentUser.role == 'client'
              ? currentUser.displayName
              : otherUserName,
          landlordId:
              currentUser.role == 'landlord' ? currentUser.id : otherUserId,
          landlordName: currentUser.role == 'landlord'
              ? currentUser.displayName
              : otherUserName,
          lastMessageTime: DateTime.now(),
          lastMessage: 'Conversation started',
          lastMessageSenderId: '',
        );

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              conversationId: conversationId!,
              conversation: conversation,
            ),
          ),
        );
      } else {
        _showError(context, 'Failed to start conversation. Please try again.');
      }
    } catch (e) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      _showError(context, 'An error occurred: ${e.toString()}');
    }
  }

  static void _showLoading(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF1565C0),
        ),
      ),
    );
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  /// Check if current user can chat with property owner
  static bool canChatWithLandlord(Property property) {
    final currentUser = Session.currentUser;

    if (currentUser == null) return false;
    if (currentUser.role != 'client') return false;
    if (currentUser.id == property.ownerId) return false;

    return true;
  }
}
